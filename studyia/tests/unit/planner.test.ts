import { describe, expect, it } from "vitest";
import { allocateBlocks, buildWeeklyPlan, subjectWeight, updateMastery } from "@/lib/planner";

const subj = (id: string, diffs = 0, mastery: number | null = null) => ({ id, name: id.toUpperCase(), difficultyTopicIds: Array.from({ length: diffs }, (_, i) => `${id}-t${i}`), mastery });

describe("allocateBlocks", () => {
  it("répartit exactement le nombre de blocs demandé", () => {
    const out = allocateBlocks({ a: 3, b: 1, c: 1 }, 10);
    expect(Object.values(out).reduce((x, y) => x + y, 0)).toBe(10);
    expect(out.a).toBeGreaterThan(out.b);
  });
  it("donne au moins un bloc par matière quand c'est possible", () => {
    const out = allocateBlocks({ a: 10, b: 0.1, c: 0.1 }, 6);
    expect(out.b).toBeGreaterThanOrEqual(1);
    expect(out.c).toBeGreaterThanOrEqual(1);
  });
});

describe("subjectWeight", () => {
  it("priorise les difficultés déclarées et la faible maîtrise", () => {
    expect(subjectWeight(subj("a", 2), 0)).toBeGreaterThan(subjectWeight(subj("b", 0), 0));
    expect(subjectWeight(subj("a", 0, 20), 0)).toBeGreaterThan(subjectWeight(subj("b", 0, 90), 0));
  });
});

describe("buildWeeklyPlan", () => {
  const base = { dailyMinutes: 30, studyDays: [1, 2, 3, 4, 5], currentAverage: 11, targetAverage: 15, includeWeeklyAssessment: true };

  it("respecte le temps quotidien sur chaque jour", () => {
    const plan = buildWeeklyPlan({ ...base, subjects: [subj("maths", 2), subj("fr", 1), subj("en"), subj("hg"), subj("svt")] });
    for (const d of [1, 2, 3, 4, 5]) {
      const total = plan.sessions.filter((s) => s.day_of_week === d).reduce((a, s) => a + s.minutes, 0);
      expect(total).toBe(30);
    }
    expect(plan.sessions.some((s) => s.day_of_week === 6)).toBe(false);
  });

  it("place une évaluation d'entraînement le dernier jour", () => {
    const plan = buildWeeklyPlan({ ...base, subjects: [subj("maths"), subj("fr")] });
    const assess = plan.sessions.filter((s) => s.activity === "assessment");
    expect(assess).toHaveLength(1);
    expect(assess[0].day_of_week).toBe(5);
    expect(assess[0].minutes).toBe(30);
  });

  it("donne plus de temps à la matière la plus difficile", () => {
    const plan = buildWeeklyPlan({ ...base, dailyMinutes: 60, subjects: [subj("maths", 3, 30), subj("en", 0, 90)] });
    const time = (id: string) => plan.sessions.filter((s) => s.subject_id === id).reduce((a, s) => a + s.minutes, 0);
    expect(time("maths")).toBeGreaterThan(time("en"));
  });

  it("cible les chapitres difficiles", () => {
    const plan = buildWeeklyPlan({ ...base, subjects: [subj("maths", 2)] });
    expect(plan.sessions.filter((s) => s.subject_id === "maths").every((s) => s.topic_id?.startsWith("maths-t"))).toBe(true);
  });

  it("fonctionne avec 15 minutes par jour et 7 jours", () => {
    const plan = buildWeeklyPlan({ ...base, dailyMinutes: 15, studyDays: [1, 2, 3, 4, 5, 6, 7], subjects: [subj("a"), subj("b"), subj("c")] });
    expect(plan.sessions.reduce((a, s) => a + s.minutes, 0)).toBe(105);
  });

  it("ne promet aucun résultat et formule l'objectif", () => {
    const plan = buildWeeklyPlan({ ...base, currentAverage: 8, targetAverage: 16, subjects: [subj("a")] });
    expect(plan.headline).toContain("8/20");
    expect(plan.rationale.join(" ")).toMatch(/sans garantie/);
  });

  it("gère l'absence de matière", () => {
    const plan = buildWeeklyPlan({ ...base, subjects: [] });
    expect(plan.sessions.filter((s) => s.subject_id)).toHaveLength(0);
  });
});

describe("updateMastery", () => {
  it("initialise puis lisse les résultats", () => {
    expect(updateMastery(null, 1, 0)).toBe(100);
    const m = updateMastery(100, 0, 10);
    expect(m).toBeLessThan(100);
    expect(m).toBeGreaterThan(50);
  });
});
