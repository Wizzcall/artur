/** Correction automatique déterministe (sans IA) des réponses courtes. */
import type { AnswerType } from "./types";

export function normalizeText(s: string): string {
  return s
    .toLowerCase()
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "")
    .replace(/[’']/g, "'")
    .replace(/[.!?;:,"«»()]/g, " ")
    .replace(/\s+/g, " ")
    .trim()
    .replace(/^(le |la |les |l'|un |une |des |the |a |an )/, "");
}

/** Interprète "3,5", "3.5", "7/2", "-2", "1 000", "50 %" ; renvoie null si non numérique. */
export function parseNumber(raw: string): number | null {
  let s = raw.trim().replace(/\s/g, "").replace(",", ".").replace(/%$/, "");
  s = s.replace(/^[a-z]=/i, ""); // "x=3"
  if (/^-?\d+(\.\d+)?\/-?\d+(\.\d+)?$/.test(s)) {
    const [a, b] = s.split("/").map(Number);
    return b === 0 ? null : a / b;
  }
  if (/^-?\d+(\.\d+)?$/.test(s)) return Number(s);
  return null;
}

export interface AutoGradeResult {
  gradable: boolean; // false => nécessite une correction par l'IA (réponse ouverte)
  correct: boolean;
}

export function autoGrade(answerType: AnswerType, answer: string, expected: string, accepted: string[] = []): AutoGradeResult {
  const a = answer ?? "";
  if (!a.trim()) return { gradable: true, correct: false };
  if (answerType === "open") return { gradable: false, correct: false };
  if (answerType === "number") {
    const got = parseNumber(a);
    const candidates = [expected, ...accepted].map(parseNumber).filter((x): x is number => x !== null);
    if (got === null || !candidates.length) return { gradable: true, correct: false };
    return { gradable: true, correct: candidates.some((exp) => Math.abs(got - exp) <= Math.max(1e-2, Math.abs(exp) * 1e-3)) };
  }
  const norm = normalizeText(a);
  const ok = [expected, ...accepted].some((e) => normalizeText(e) === norm);
  if (answerType === "choice") return { gradable: true, correct: ok };
  return { gradable: true, correct: ok };
}

/** Note sur 20 arrondie au demi-point. */
export function toScore20(earned: number, total: number): number {
  if (total <= 0) return 0;
  return Math.round((earned / total) * 20 * 2) / 2;
}
