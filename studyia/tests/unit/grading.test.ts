import { describe, expect, it } from "vitest";
import { autoGrade, normalizeText, parseNumber, toScore20 } from "@/lib/grading";

describe("parseNumber", () => {
  it.each([
    ["3,5", 3.5], ["3.5", 3.5], ["7/2", 3.5], ["-2", -2], ["1 000", 1000], ["50 %", 50], ["x = 4", 4], ["x=-3", -3],
  ])("%s → %d", (raw, n) => expect(parseNumber(raw)).toBeCloseTo(n));
  it("refuse le texte et la division par zéro", () => {
    expect(parseNumber("douze")).toBeNull();
    expect(parseNumber("1/0")).toBeNull();
  });
});

describe("autoGrade", () => {
  it("accepte une fraction équivalente à une réponse décimale", () => {
    expect(autoGrade("number", "11/12", "11/12").correct).toBe(true);
    expect(autoGrade("number", "0,917", "11/12").correct).toBe(true);
    expect(autoGrade("number", "0,8", "11/12").correct).toBe(false);
  });
  it("ignore casse, accents et articles pour les réponses courtes", () => {
    expect(autoGrade("text", "Cellule", "la cellule").correct).toBe(true);
    expect(autoGrade("text", "LA SOCIALISATION.", "socialisation").correct).toBe(true);
    expect(autoGrade("text", "noyau", "la cellule").correct).toBe(false);
  });
  it("utilise les variantes acceptées", () => {
    expect(autoGrade("text", "u=ri", "U = R × I", ["u=ri"]).correct).toBe(true);
  });
  it("renvoie les réponses ouvertes vers la correction IA", () => {
    expect(autoGrade("open", "Ma réponse rédigée", "…").gradable).toBe(false);
  });
  it("compte une réponse vide comme fausse", () => {
    expect(autoGrade("number", "  ", "4")).toEqual({ gradable: true, correct: false });
  });
});

describe("toScore20", () => {
  it("arrondit au demi-point", () => {
    expect(toScore20(7, 10)).toBe(14);
    expect(toScore20(13, 17)).toBe(15.5);
    expect(toScore20(0, 0)).toBe(0);
  });
});

describe("normalizeText", () => {
  it("normalise", () => expect(normalizeText("  L'Été,  chaud ! ")).toBe("ete chaud"));
});
