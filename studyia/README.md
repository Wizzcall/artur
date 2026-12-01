# STUDYIA — coach scolaire intelligent

Plateforme éducative SaaS (collège, lycée, université) : questionnaire d'orientation, programme de travail personnalisé et adaptatif, professeur IA, générateur d'exercices et d'évaluations chronométrées, tableau de bord de progression, abonnements Stripe et espace administrateur.

**Stack** : Next.js 16 (App Router, Route Handlers, `proxy.ts`) · React 19 · TypeScript · Tailwind CSS 4 · Supabase (PostgreSQL + Auth + RLS) · Stripe · IA indépendante du fournisseur (Anthropic, API compatible OpenAI, ou démonstration) · Zod · Recharts · Vitest · Playwright.

---

## 1. Installation

Prérequis : Node.js ≥ 20.9 (testé avec Node 22), npm.

```bash
cd studyia
npm install
cp .env.example .env.local
```

Sans aucune configuration, l'application fonctionne immédiatement en **mode local** :
stockage dans `.data/studyia-local.json`, comptes locaux (mots de passe hachés scrypt, sessions signées HMAC), IA de démonstration, paiements simulés. Ce mode sert au développement et aux démonstrations ; il est **refusé en production**.

## 2. Lancer le serveur

```bash
npm run dev            # développement : http://localhost:3000
npm run build && npm start   # production
```

Pour devenir administrateur en local : mettre `ADMIN_EMAILS=ton@email.fr` dans `.env.local`, puis créer le compte (ou se reconnecter). L'espace admin est sur `/admin`.

## 3. Configurer Supabase

1. Créer un projet sur supabase.com (région UE recommandée pour des élèves européens).
2. Appliquer le schéma, soit avec la CLI :
   ```bash
   npx supabase link --project-ref <ref>
   npx supabase db push            # applique supabase/migrations/
   psql "$DATABASE_URL" -f supabase/seed.sql
   ```
   soit en collant `supabase/migrations/20261201000000_init.sql` puis `supabase/seed.sql` dans l'éditeur SQL.
3. Renseigner `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY` et `SUPABASE_SERVICE_ROLE_KEY`.
4. Dans Authentication → URL Configuration : Site URL = `NEXT_PUBLIC_APP_URL`, et ajouter `<APP_URL>/auth/callback` aux Redirect URLs. Activer la confirmation d'e-mail et configurer un SMTP (l'envoi par défaut de Supabase est très limité).
5. Premier administrateur : `ADMIN_EMAILS`, ou en SQL : `update profiles set role = 'admin' where email = '…';`

Le catalogue est généré depuis `src/server/seed/catalog.ts` : `npm run db:seed-sql` régénère `supabase/seed.sql`.

**Sécurité des données** (testée, voir §6) : RLS activée sur toutes les tables ; chaque élève ne lit que ses lignes ; les corrigés (`exercise_solutions`, `assessment_answer_keys`) n'ont aucune politique et sont inaccessibles côté client ; un trigger empêche un utilisateur de modifier son rôle ou son statut ; abonnements et consommation ne sont modifiables que par le serveur ; le quota IA est consommé par une fonction SQL atomique (`consume_ai_quota`, verrou de ligne). Le serveur accède aux données avec le rôle service **après** vérification de la session (`supabase.auth.getUser()`) et filtre systématiquement par l'identifiant de l'utilisateur ; la RLS est la seconde barrière.

## 4. Configurer l'IA

Tous les appels passent par `src/server/ai/service.ts` (AIService), côté serveur uniquement. Chaque réponse structurée est validée par un schéma Zod (une nouvelle tentative, puis erreur propre) ; un appel échoué rembourse les crédits.

| Fournisseur | Variables |
|---|---|
| **Claude / Anthropic (fournisseur par défaut)** | `AI_API_KEY` (ou `ANTHROPIC_API_KEY`), `AI_MODEL` facultatif — défaut `claude-opus-5-5`, avec repli automatique côté serveur en cas de refus de sécurité |
| Compatible OpenAI (Mistral, Groq, vLLM, Ollama…) | `AI_PROVIDER=openai-compatible`, `AI_BASE_URL`, `AI_MODEL`, `AI_API_KEY` |
| Démonstration | rien (ou `AI_PROVIDER=mock`) |

**Coûts IA — à arbitrer avant le lancement.** Avec le modèle par défaut (Opus 5.5 : 4 $ / 20 $ par million de jetons), une question au professeur coûte environ 0,02 à 0,04 $ : 150 crédits (formule Standard à 1 €) peuvent coûter plusieurs euros. Pour rester rentable, configurer un modèle plus économique (`AI_MODEL=claude-haiku-5-5`, environ 40 fois moins cher) et/ou ajuster les quotas dans l'admin. Mesurer la qualité pédagogique sur un échantillon avant de choisir.

Données transmises au modèle : uniquement le contexte scolaire (classe, matières, chapitres difficiles, objectif, résultats récents) et le contenu de la question. Jamais d'e-mail, d'identifiant ni de pseudo.

**Mode démonstration** : exercices de mathématiques générés par algorithmes (réponses exactes, vérifiées par les tests), banque de questions rédigées pour quelques matières, réponses génériques du professeur, clairement signalées dans l'interface.

## 5. Configurer Stripe

1. Dans Stripe (mode test d'abord), créer un produit par formule payante avec un **Price** mensuel récurrent (1 €, 5 €, 10 €).
2. Dans `/admin/abonnements`, coller chaque identifiant `price_…` sur la formule correspondante.
3. Configurer le Customer Portal (résiliation, moyen de paiement, factures ; changement de formule facultatif).
4. Créer un webhook vers `<APP_URL>/api/stripe/webhook` avec les événements `checkout.session.completed`, `customer.subscription.created|updated|deleted`, `invoice.paid`, `invoice.payment_failed`. Renseigner `STRIPE_WEBHOOK_SECRET`.
   En local : `stripe listen --forward-to localhost:3000/api/stripe/webhook`.
5. `STRIPE_SECRET_KEY=sk_test_…` → paiements de test. Une clé `sk_live_…` est **désactivée** tant que `STRIPE_LIVE_MODE_CONFIRMED=true` n'est pas défini.

Fonctionnement : l'abonnement n'est jamais activé au retour du navigateur ; il l'est uniquement à réception d'un webhook dont la signature est vérifiée (idempotence via la table `stripe_events`). Les renouvellements (`invoice.paid`) prolongent la période ; un impayé passe en `past_due` ; sans renouvellement confirmé 3 jours après l'échéance, l'accès retombe sur la formule gratuite. Changement de formule : mise à jour Stripe avec prorata. Résiliation : en fin de période.

Modifier un prix dans l'admin change l'affichage, pas Stripe : créer un nouveau Price et coller son identifiant.

## 6. Tests

```bash
npm run typecheck   # TypeScript strict
npm test            # 50 tests unitaires (planning, correction automatique, validation IA, générateurs, formules)
npm run test:db     # migrations + seed sur un PostgreSQL éphémère + tests RLS/sécurité (nécessite les binaires PostgreSQL)
```

Tests de bout en bout (API + navigateur Playwright, desktop et mobile, captures dans `test-results/screenshots`) :

```bash
npm run build
ALLOW_LOCAL_BACKEND_IN_PRODUCTION=true ALLOW_DEMO_BILLING=true ADMIN_EMAILS=admin-e2e@studyia.test AI_RATE_LIMIT_PER_MINUTE=1000 LOCAL_DATA_FILE=.data/e2e.json NEXT_PUBLIC_APP_URL=http://localhost:3100 npx next start -p 3100
```

```bash
BASE_URL=http://localhost:3100 npm run test:e2e
```

Couverture E2E (42 scénarios) : inscription et validation, connexion, redirections, questionnaire (API et interface), programme, exercices (corrigés jamais exposés, indices dans l'ordre comptés côté serveur, correction juste/fausse), isolation entre élèves, CSRF, professeur IA, évaluation (format imposé par la formule, chronomètre serveur, note sur 20, double rendu interdit), quotas (alerte 80 %, blocage 100 % sans débit), restrictions par formule (402), abonnement démo / changement / résiliation / réactivation, signature webhook, droits admin, gestion du catalogue, tarifs modifiables, signalements, journal, désactivation de compte, export RGPD et suppression du compte, mode sombre, absence de débordement mobile, absence d'erreur console.

**Non testé ici** (aucun identifiant disponible dans l'environnement de développement) : appels réels à Supabase Auth/PostgREST, à un modèle d'IA réel et à Stripe. Le code de ces intégrations est typé et compilé, et le schéma SQL est testé sur PostgreSQL, mais il faut exécuter les scénarios ci-dessus contre un projet Supabase de préproduction, une clé IA et Stripe en mode test avant d'ouvrir au public.

## 7. Déployer

Recommandation : Vercel (ou tout hébergeur Node.js) + Supabase.

1. Importer le dossier `studyia` (Root Directory), définir toutes les variables de `.env.example` (sans `ALLOW_LOCAL_BACKEND_IN_PRODUCTION`).
2. Appliquer les migrations sur la base de production, puis déployer.
3. Pointer le webhook Stripe sur l'URL de production.
4. Vérifier `GET /api/health`.

**Montée en charge (plusieurs milliers d'utilisateurs et au-delà)** : serveur sans état (instances multiples possibles), sessions dans des cookies, quotas garantis atomiquement en base, statistiques admin agrégées en SQL (`admin_global_stats`), index sur toutes les requêtes par utilisateur et par date, pagination de l'admin. À prévoir ensuite : un limiteur de débit partagé (Upstash Redis ou équivalent ; l'actuel est par instance), le pooler de connexions Supabase, une file d'attente pour les générations IA longues en période de forte charge, et du monitoring (Sentry, logs).

## Avant l'ouverture au public (checklist)

- [ ] Faire valider la politique de confidentialité et les CGU (identité de l'éditeur, contact, médiateur, rétractation pour les abonnements) ; analyse d'impact (AIPD) recommandée pour des mineurs.
- [ ] Vérifier le parcours de consentement parental pour les moins de 15 ans selon votre conseil juridique.
- [ ] Signer les DPA avec Supabase, Stripe et le fournisseur d'IA ; choisir une région UE.
- [ ] Faire relire et valider les chapitres du catalogue (tous marqués « non vérifié »).
- [ ] Choisir le modèle IA et les quotas selon les coûts réels (voir §4) ; tester la qualité pédagogique.
- [ ] Configurer SMTP, domaine, Stripe en live, sauvegardes Supabase (PITR), monitoring.
- [ ] Exécuter la suite E2E contre la préproduction.

## Architecture

```
src/
  app/(marketing)/      accueil, tarifs, matières, confidentialité, CGU, fonctionnement de l'IA
  app/(auth)/           connexion, inscription, mot de passe oublié
  app/onboarding/       questionnaire en 7 étapes
  app/app/              espace élève (tableau de bord, professeur, exercices, évaluations, programme, fiches, progression, abonnement, compte)
  app/admin/            espace administrateur
  app/api/              Route Handlers (validation Zod, contrôle des droits côté serveur)
  server/auth/          sessions Supabase ou locales
  server/db/            accès aux données (Supabase / stockage local)
  server/ai/            AIService, fournisseurs, schémas de validation, mode démo
  server/services/      logique métier (programme, exercices, évaluations, quotas, facturation, admin, RGPD)
  lib/                  types, algorithme de planning, correction automatique, formules
supabase/migrations/    schéma SQL + RLS     supabase/tests/   tests de sécurité SQL
```

Ajouter une formation : `/admin/catalogue` → « Niveaux / formations » (ex. BTS), puis ses matières et chapitres. Aucun code à modifier.
