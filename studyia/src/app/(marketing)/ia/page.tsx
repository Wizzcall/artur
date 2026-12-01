import type { Metadata } from "next";

export const metadata: Metadata = { title: "Comment fonctionne l'IA" };

export default function AiPage() {
  return (
    <article className="mx-auto max-w-3xl px-4 py-16 text-[15px] leading-relaxed [&_h2]:mt-10 [&_h2]:font-display [&_h2]:text-xl [&_h2]:font-bold [&_li]:mt-1.5 [&_p]:mt-3 [&_ul]:mt-3 [&_ul]:list-disc [&_ul]:pl-6">
      <h1 className="font-display text-3xl font-extrabold">Comment fonctionne l&apos;IA de STUDYIA</h1>

      <h2>Ce que fait l&apos;IA</h2>
      <ul>
        <li>Expliquer des notions de cours à ton niveau, avec une pédagogie progressive : explication, exemple, vérification, exercice, indices, correction.</li>
        <li>Créer des exercices et des évaluations d&apos;entraînement originaux.</li>
        <li>Corriger les réponses rédigées et analyser tes erreurs.</li>
        <li>Rédiger des fiches de révision et des objectifs de séance (selon ta formule).</li>
      </ul>

      <h2>Ce que l&apos;IA ne fait pas</h2>
      <ul>
        <li>Elle ne fait pas tes devoirs à ta place : si tu indiques travailler sur un devoir noté ou une évaluation en cours, elle te guide avec des explications et des indices, sans fournir de réponse toute faite à rendre.</li>
        <li>Elle ne connaît pas ta moyenne réelle : les « notes » STUDYIA sont des notes d&apos;entraînement.</li>
        <li>Elle ne garantit aucune amélioration de tes résultats scolaires.</li>
      </ul>

      <h2>Fiabilité</h2>
      <p>Une IA peut se tromper. Les réponses numériques, QCM et mots exacts sont corrigés automatiquement à partir d&apos;un corrigé, et chaque contenu généré est vérifié (format, cohérence) avant d&apos;être affiché. En cas de doute, compare avec ton cours ou demande à ton professeur, et utilise le bouton « Signaler » : nos administrateurs examinent chaque signalement.</p>
      <p>Les chapitres du catalogue portant la mention « non vérifié » n&apos;ont pas encore été relus par l&apos;équipe pédagogique.</p>

      <h2>Données transmises</h2>
      <p>Seul le contexte scolaire utile est transmis au fournisseur d&apos;IA (classe, matières, chapitres difficiles, objectif, résultats récents) ainsi que ta question ou ta réponse. Aucun identifiant, e-mail ou pseudo n&apos;est envoyé. N&apos;écris pas d&apos;informations personnelles dans tes messages.</p>

      <h2>Crédits IA</h2>
      <p>Chaque formule inclut un nombre de crédits mensuels. Une question au professeur coûte 1 crédit, une génération d&apos;évaluation 2 crédits. Si un appel échoue, aucun crédit n&apos;est débité.</p>

      <h2>Bien-être</h2>
      <p>Si tu traverses une période difficile ou si tu es victime de harcèlement, parles-en à un adulte de confiance. En France : 3018 (harcèlement, gratuit et anonyme), 119 (enfance en danger), 112 en cas d&apos;urgence.</p>
    </article>
  );
}
