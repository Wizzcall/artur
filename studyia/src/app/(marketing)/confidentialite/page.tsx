import type { Metadata } from "next";

export const metadata: Metadata = { title: "Politique de confidentialité" };

export default function PrivacyPage() {
  return (
    <article className="mx-auto max-w-3xl px-4 py-16 text-[15px] leading-relaxed [&_h2]:mt-10 [&_h2]:font-display [&_h2]:text-xl [&_h2]:font-bold [&_li]:mt-1.5 [&_p]:mt-3 [&_ul]:mt-3 [&_ul]:list-disc [&_ul]:pl-6">
      <h1 className="font-display text-3xl font-extrabold">Politique de confidentialité</h1>
      <p className="text-sm text-muted">Version du 1er décembre 2026. Document à faire valider par un conseil juridique avant l&apos;ouverture au public (voir README, « Avant l&apos;ouverture »).</p>

      <h2>En résumé</h2>
      <ul>
        <li>Nous collectons uniquement ce qui est nécessaire pour t&apos;accompagner dans ta scolarité.</li>
        <li>Nous ne te demandons ni ton nom complet, ni ton adresse, ni ton établissement scolaire.</li>
        <li>Tes données scolaires ne servent jamais à de la publicité ciblée et ne sont jamais revendues.</li>
        <li>Tu peux exporter ou supprimer ton compte et toutes tes données à tout moment depuis « Mon compte ».</li>
      </ul>

      <h2>Données collectées</h2>
      <ul>
        <li><b>Compte :</b> adresse e-mail et mot de passe (stocké sous forme chiffrée irréversible par notre prestataire d&apos;authentification). Prénom ou pseudo facultatif.</li>
        <li><b>Profil scolaire :</b> niveau, classe, moyenne actuelle (facultative) et moyenne visée, temps de travail souhaité, matières et difficultés choisies.</li>
        <li><b>Activité pédagogique :</b> exercices, réponses, évaluations, notes d&apos;entraînement, séances du programme, fiches de révision, signalements.</li>
        <li><b>Consommation :</b> nombre et type d&apos;utilisations de l&apos;IA (pour appliquer les quotas de ta formule).</li>
        <li><b>Abonnement :</b> formule, statut et identifiants techniques Stripe. Les coordonnées bancaires sont saisies et conservées exclusivement par Stripe.</li>
      </ul>
      <p>Les conversations avec le professeur IA ne sont pas conservées sur nos serveurs : elles restent dans ton navigateur le temps de la session.</p>

      <h2>Finalités et bases légales</h2>
      <ul>
        <li>Fournir le service (programme, exercices, corrections, suivi) — exécution du contrat.</li>
        <li>Gérer les abonnements et la facturation — exécution du contrat et obligations légales.</li>
        <li>Sécuriser la plateforme et prévenir les abus (quotas, limitation de débit, journal d&apos;administration) — intérêt légitime.</li>
      </ul>

      <h2>Intelligence artificielle</h2>
      <p>Pour générer explications, exercices et corrections, STUDYIA envoie à un fournisseur d&apos;IA uniquement le contexte scolaire strictement utile (classe, matières, chapitres difficiles, moyenne visée, résultats d&apos;entraînement récents) et le contenu de ta question ou de ta réponse. <b>Ni ton e-mail, ni ton identifiant, ni ton pseudo ne sont transmis.</b> Évite d&apos;écrire des informations personnelles dans tes messages. Voir la page « Comment fonctionne l&apos;IA ».</p>

      <h2>Élèves mineurs</h2>
      <p>En France, un mineur de moins de 15 ans doit obtenir l&apos;accord d&apos;un titulaire de l&apos;autorité parentale pour s&apos;inscrire. Cette confirmation est demandée à l&apos;inscription. Un parent peut demander l&apos;accès, l&apos;export ou la suppression des données de son enfant via le contact ci-dessous.</p>

      <h2>Durées de conservation</h2>
      <ul>
        <li>Données du compte et d&apos;apprentissage : tant que le compte est actif. Suppression immédiate et définitive à la suppression du compte.</li>
        <li>Données de facturation : conservées par Stripe selon ses obligations légales.</li>
      </ul>

      <h2>Sous-traitants</h2>
      <ul>
        <li>Hébergement de la base de données et authentification : Supabase.</li>
        <li>Paiements : Stripe.</li>
        <li>Intelligence artificielle : le fournisseur configuré par l&apos;éditeur (par défaut Anthropic).</li>
        <li>Hébergement de l&apos;application : selon le déploiement (par exemple Vercel).</li>
      </ul>

      <h2>Tes droits</h2>
      <p>Tu disposes des droits d&apos;accès, de rectification, d&apos;effacement, de limitation, d&apos;opposition et de portabilité. L&apos;export et la suppression sont disponibles directement dans « Mon compte ». Pour toute autre demande, contacte l&apos;éditeur (adresse de contact à renseigner avant l&apos;ouverture). Tu peux également saisir la CNIL.</p>
    </article>
  );
}
