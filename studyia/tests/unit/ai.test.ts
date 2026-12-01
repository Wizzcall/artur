import { describe, expect, it } from "vitest";
import { AssessmentSchema, ExerciseSetSchema, GradeSchema, extractJson } from "@/server/ai/schemas";
import { demoExercises, demoGradeOpen } from "@/server/ai/demo";
import { autoGrade } from "@/lib/grading";
import { planHighlights, DEFAULT_PLANS } from "@/lib/plans";

describe("extractJson", () => {
  it("extrait le JSON d'un bloc de code", () => {
    expect(extractJson('Voici :\n```json\n{"a":1}\n```')).toEqual({ a: 1 });
    expect(extractJson('blabla {"b":[1,2]} fin')).toEqual({ b: [1, 2] });
  });
  it("échoue proprement sans JSON", () => expect(() => extractJson("pas de json")).toThrow());
});

describe("validation des réponses IA", () => {
  const valid = { exercises: [{ statement: "Combien font 2 + 2 ?", difficulty: 1, skill: "Calcul", answer_type: "number", choices: null, expected_answer: "4", accepted_answers: [], hints: ["Compte sur tes doigts"], solution: "2 + 2 = 4", points: 1 }] };
  it("accepte un lot d'exercices valide", () => expect(ExerciseSetSchema.safeParse(valid).success).toBe(true));
  it("refuse un QCM dont la réponse n'est pas parmi les choix", () => {
    const bad = { exercises: [{ ...valid.exercises[0], answer_type: "choice", choices: ["1", "2"], expected_answer: "4" }] };
    expect(ExerciseSetSchema.safeParse(bad).success).toBe(false);
  });
  it("refuse un exercice sans indice ou une difficulté hors bornes", () => {
    expect(ExerciseSetSchema.safeParse({ exercises: [{ ...valid.exercises[0], hints: [] }] }).success).toBe(false);
    expect(ExerciseSetSchema.safeParse({ exercises: [{ ...valid.exercises[0], difficulty: 7 }] }).success).toBe(false);
  });
  it("borne le score de correction", () => {
    expect(GradeSchema.safeParse({ is_correct: true, score_ratio: 1.4, summary: "ok bien" }).success).toBe(false);
  });
  it("valide une évaluation", () => {
    const a = { title: "Test", questions: [{ statement: "Question longue", skill: "Lexique", answer_type: "text", choices: null, expected_answer: "x", accepted_answers: [], solution: "parce que", points: 2 }] };
    expect(AssessmentSchema.safeParse(a).success).toBe(true);
  });
});

describe("générateur de démonstration", () => {
  const topics = ["Équations du premier degré", "Fractions", "Pourcentages", "Théorème de Pythagore", "Proportionnalité", "Probabilités", "Fonctions linéaires et affines", "Puissances", "Second degré", "Nombres relatifs", "Nombres décimaux"];
  it.each(topics)("produit des exercices de maths valides et justes : %s", (topic) => {
    for (const d of [1, 2, 3] as const) {
      const list = demoExercises({ subjectSlug: "maths", subjectName: "Mathématiques", topicTitle: topic, difficulty: d, count: 4 });
      expect(ExerciseSetSchema.safeParse({ exercises: list }).success).toBe(true);
      // la réponse attendue est bien reconnue par le correcteur automatique
      for (const ex of list) expect(autoGrade(ex.answer_type, ex.expected_answer, ex.expected_answer, ex.accepted_answers).correct).toBe(true);
    }
  });
  it("vérifie l'exactitude d'une équation générée", () => {
    for (let i = 0; i < 50; i++) {
      const [ex] = demoExercises({ subjectSlug: "maths", subjectName: "Maths", topicTitle: "Équations", difficulty: 3, count: 1 });
      const m = ex.statement.match(/(-?\d+)x ([+−]) (\d+) = (-?\d+)/)!;
      const a = Number(m[1]), b = (m[2] === "+" ? 1 : -1) * Number(m[3]), c = Number(m[4]);
      expect(a * Number(ex.expected_answer) + b).toBe(c);
    }
  });
  it("produit des exercices valides pour les autres matières", () => {
    for (const slug of ["francais", "anglais", "histoire", "svt", "philosophie", "nsi"]) {
      const list = demoExercises({ subjectSlug: slug, subjectName: slug, topicTitle: "Chapitre test", difficulty: 2, count: 5 });
      expect(list).toHaveLength(5);
      expect(ExerciseSetSchema.safeParse({ exercises: list }).success).toBe(true);
    }
  });
  it("note une réponse ouverte entre 0 et 1", () => {
    const g = demoGradeOpen("La socialisation est le processus par lequel un individu intériorise les normes.", "processus individu intériorise normes valeurs société");
    expect(GradeSchema.safeParse(g).success).toBe(true);
    expect(g.score_ratio).toBeGreaterThan(0.4);
  });
});

describe("arguments commerciaux", () => {
  it("sont dérivés des fonctionnalités réelles", () => {
    const free = planHighlights(DEFAULT_PLANS[0]);
    const max = planHighlights(DEFAULT_PLANS[3]);
    expect(free.join()).not.toMatch(/Fiches de révision/);
    expect(max.join()).toMatch(/Fiches de révision/);
    expect(max[0]).toBe("1500 crédits IA par mois");
  });
  it("prix conformes au cahier des charges", () => {
    expect(DEFAULT_PLANS.map((p) => p.price_cents)).toEqual([0, 100, 500, 1000]);
  });
});
