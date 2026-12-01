import type { Metadata } from "next";

export const metadata: Metadata = { title: "Conditions d'utilisation" };

export default function TermsPage() {
  return (
    <article className="mx-auto max-w-3xl px-4 py-16 text-[15px] leading-relaxed [&_h2]:mt-10 [&_h2]:font-display [&_h2]:text-xl [&_h2]:font-bold [&_li]:mt-1.5 [&_p]:mt-3 [&_ul]:mt-3 [&_ul]:list-disc [&_ul]:pl-6">
      <h1 className="font-display text-3xl font-extrabold">Conditions générales d&apos;utilisation</h1>
      <p className="text-sm text-muted">Modèle de travail à compléter (identité de l&apos;éditeur, médiateur de la consommation, droit de rétractation) et à faire valider juridiquement avant l&apos;ouverture au public.</p>
      <h2>1. Objet</h2>
      <p>STUDYIA est un service d&apos;accompagnement scolaire en ligne utilisant l&apos;intelligence artificielle. Il complète, sans les remplacer, l&apos;enseignement et les conseils des professeurs.</p>
      <h2>2. Inscription</h2>
      <p>L&apos;inscription nécessite une adresse e-mail valide. Les mineurs de moins de 15 ans doivent disposer de l&apos;accord d&apos;un titulaire de l&apos;autorité parentale.</p>
      <h2>3. Usage responsable</h2>
      <ul>
        <li>Le service est destiné à l&apos;apprentissage : il ne doit pas être utilisé pour tricher lors d&apos;une évaluation.</li>
        <li>Il est interdit de tenter de contourner les quotas, d&apos;accéder aux données d&apos;autrui ou de détourner l&apos;IA de son usage pédagogique.</li>
      </ul>
      <h2>4. Absence de garantie de résultat</h2>
      <p>STUDYIA ne garantit aucune amélioration de moyenne ou réussite à un examen. Les contenus générés par l&apos;IA peuvent comporter des erreurs.</p>
      <h2>5. Abonnements</h2>
      <p>Les formules payantes sont mensuelles, renouvelées automatiquement et résiliables à tout moment ; l&apos;accès reste actif jusqu&apos;à la fin de la période payée. Les changements de formule sont calculés au prorata par notre prestataire de paiement. Les tarifs en vigueur sont affichés sur la page Tarifs.</p>
      <h2>6. Suspension</h2>
      <p>Un compte peut être désactivé en cas d&apos;usage contraire aux présentes conditions.</p>
      <h2>7. Données personnelles</h2>
      <p>Voir la politique de confidentialité.</p>
    </article>
  );
}
