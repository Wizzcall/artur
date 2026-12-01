/**
 * Tests de bout en bout de STUDYIA contre un serveur réellement démarré.
 *
 *   BASE_URL=http://localhost:3100 node scripts/e2e.mjs
 *
 * Le serveur doit tourner avec ADMIN_EMAILS contenant admin-e2e@studyia.test
 * et AI_RATE_LIMIT_PER_MINUTE élevé (voir README, section Tests).
 * Partie 1 : parcours API complets (inscription → programme → exercices → évaluations → quotas → abonnements → admin → RGPD).
 * Partie 2 : parcours navigateur (Playwright) sur ordinateur et mobile, avec captures d'écran.
 */
import { createRequire } from "node:module";
import fs from "node:fs";
import path from "node:path";

const BASE = process.env.BASE_URL || "http://localhost:3100";
const SHOTS = process.env.SCREENSHOTS_DIR || "test-results/screenshots";
const run = Date.now().toString(36);
let passed = 0;
const failures = [];

async function test(name, fn) {
  try {
    await fn();
    passed++;
    console.log(`  ✓ ${name}`);
  } catch (e) {
    failures.push({ name, error: e });
    console.log(`  ✗ ${name}\n      ${e.message}`);
  }
}
function assert(cond, msg) {
  if (!cond) throw new Error(msg);
}

/** Client HTTP avec gestion de cookies (une session par utilisateur). */
class Client {
  cookies = new Map();
  async req(method, url, body, headers = {}) {
    const res = await fetch(BASE + url, {
      method,
      redirect: "manual",
      headers: {
        ...(body !== undefined ? { "Content-Type": "application/json" } : {}),
        Cookie: [...this.cookies].map(([k, v]) => `${k}=${v}`).join("; "),
        ...headers,
      },
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });
    for (const c of res.headers.getSetCookie?.() ?? []) {
      const [pair] = c.split(";");
      const i = pair.indexOf("=");
      const k = pair.slice(0, i), v = pair.slice(i + 1);
      if (v === "" || /Max-Age=0/i.test(c)) this.cookies.delete(k); else this.cookies.set(k, v);
    }
    let json = null;
    const text = await res.text();
    try { json = JSON.parse(text); } catch { json = text; }
    return { status: res.status, json, headers: res.headers };
  }
  get(u) { return this.req("GET", u); }
  post(u, b = {}) { return this.req("POST", u, b); }
  patch(u, b = {}) { return this.req("PATCH", u, b); }
  del(u, b) { return this.req("DELETE", u, b); }
}

const PASSWORD = "Studyia2026!";

async function signup(c, email) {
  const r = await c.post("/api/auth/signup", { email, password: PASSWORD, acceptTerms: true, ageConfirmation: true });
  assert(r.status === 200, `inscription ${email} : ${r.status} ${JSON.stringify(r.json)}`);
  return r;
}

/** Résout « ax ± b = c » à partir de l'énoncé généré. */
function solveEquation(statement) {
  const m = statement.match(/(-?\d+)x ([+−]) (\d+) = (-?\d+)/);
  if (!m) return null;
  const a = Number(m[1]), b = (m[2] === "+" ? 1 : -1) * Number(m[3]), c = Number(m[4]);
  return (c - b) / a;
}

async function apiSuite() {
  console.log("\n▶ Parcours API");
  const A = new Client(), B = new Client(), admin = new Client(), anon = new Client();
  const emailA = `eleve-a-${run}@studyia.test`, emailB = `eleve-b-${run}@studyia.test`;
  let catalog, maths, francais, topics, exercises, assessmentId;

  await test("santé du serveur", async () => {
    const r = await anon.get("/api/health");
    assert(r.status === 200 && r.json.status === "ok", JSON.stringify(r.json));
  });

  await test("inscription : validation des champs (mot de passe faible, consentement)", async () => {
    let r = await anon.post("/api/auth/signup", { email: "x@studyia.test", password: "abc", acceptTerms: true, ageConfirmation: true });
    assert(r.status === 400, `attendu 400, reçu ${r.status}`);
    r = await anon.post("/api/auth/signup", { email: "x@studyia.test", password: PASSWORD, acceptTerms: false, ageConfirmation: true });
    assert(r.status === 400, `attendu 400 sans consentement, reçu ${r.status}`);
  });

  await test("inscription de deux élèves", async () => {
    await signup(A, emailA);
    await signup(B, emailB);
    const dup = await new Client().post("/api/auth/signup", { email: emailA, password: PASSWORD, acceptTerms: true, ageConfirmation: true });
    assert(dup.status === 409, `doublon : ${dup.status}`);
  });

  await test("accès sans session refusé (401) et redirection des pages", async () => {
    const r = await anon.get("/api/usage");
    assert(r.status === 401, `reçu ${r.status}`);
    const p = await anon.get("/app");
    assert([302, 307].includes(p.status) && p.headers.get("location")?.includes("/connexion"), `page /app : ${p.status}`);
  });

  await test("un élève non configuré est envoyé vers le questionnaire", async () => {
    const p = await A.get("/app");
    assert([302, 307].includes(p.status) && p.headers.get("location")?.includes("/onboarding"), `reçu ${p.status} ${p.headers.get("location")}`);
  });

  await test("connexion : mauvais mot de passe refusé, bon accepté", async () => {
    const bad = await new Client().post("/api/auth/signin", { email: emailA, password: "mauvais123" });
    assert(bad.status === 401, `reçu ${bad.status}`);
    const c = new Client();
    const ok = await c.post("/api/auth/signin", { email: emailA, password: PASSWORD });
    assert(ok.status === 200 && ok.json.redirect === "/onboarding", JSON.stringify(ok.json));
  });

  await test("catalogue : niveaux et matières du collège", async () => {
    const r = await anon.get("/api/catalog/subjects?cycle=college");
    catalog = r.json;
    assert(catalog.levels.map((l) => l.id).join() === "6e,5e,4e,3e", "niveaux collège");
    maths = catalog.subjects.find((s) => s.slug === "maths");
    francais = catalog.subjects.find((s) => s.slug === "francais");
    assert(maths && francais && catalog.subjects.length === 13, `${catalog.subjects.length} matières`);
    const t = await anon.get(`/api/catalog/topics?subjectIds=${maths.id},${francais.id}&levelId=4e`);
    topics = t.json.topics;
    assert(topics.some((x) => x.title === "Équations du premier degré"), "chapitre équations 4e");
    assert(!topics.some((x) => x.title === "Théorème de Thalès"), "les chapitres de 3e ne doivent pas apparaître en 4e");
  });

  await test("questionnaire : rejet d'une classe incohérente", async () => {
    const r = await A.post("/api/onboarding", { cycle: "college", levelId: "terminale", currentAverage: 10, targetAverage: 15, dailyMinutes: 30, subjectIds: [maths.id], difficultyTopicIds: [] });
    assert(r.status === 400, `reçu ${r.status}`);
  });

  await test("questionnaire complet → programme personnalisé généré", async () => {
    const eq = topics.find((x) => x.title === "Équations du premier degré");
    const r = await A.post("/api/onboarding", { cycle: "college", levelId: "4e", currentAverage: 10, targetAverage: 15, dailyMinutes: 30, subjectIds: [maths.id, francais.id], difficultyTopicIds: [eq.id], displayName: "Léa" });
    assert(r.status === 200, `${r.status} ${JSON.stringify(r.json)}`);
    const { plan, sessions } = r.json.plan;
    assert(plan.summary.headline.includes("10/20") && plan.summary.headline.includes("15/20"), plan.summary.headline);
    const perDay = {};
    for (const s of sessions) perDay[s.day_of_week] = (perDay[s.day_of_week] ?? 0) + s.minutes;
    assert(Object.values(perDay).every((m) => m === 30), `minutes/jour ${JSON.stringify(perDay)}`);
    assert(sessions.some((s) => s.activity === "assessment"), "évaluation hebdomadaire");
    const mathsTime = sessions.filter((s) => s.subject_id === maths.id).reduce((a, s) => a + s.minutes, 0);
    const frTime = sessions.filter((s) => s.subject_id === francais.id).reduce((a, s) => a + s.minutes, 0);
    assert(mathsTime > frTime, `les maths (difficulté) doivent avoir plus de temps : ${mathsTime} vs ${frTime}`);
    await B.post("/api/onboarding", { cycle: "college", levelId: "3e", currentAverage: null, targetAverage: 14, dailyMinutes: 15, subjectIds: [francais.id], difficultyTopicIds: [] });
  });

  await test("tableau de bord accessible après le questionnaire", async () => {
    const p = await A.get("/app");
    assert(p.status === 200 && String(p.json).includes("Bonjour Léa"), `statut ${p.status}`);
  });

  await test("génération d'exercices : réponses jamais exposées au navigateur", async () => {
    const eq = topics.find((x) => x.title === "Équations du premier degré");
    const r = await A.post("/api/exercises", { subjectId: maths.id, topicId: eq.id, difficulty: 2, count: 3 });
    assert(r.status === 200 && r.json.exercises.length === 3, `${r.status} ${JSON.stringify(r.json).slice(0, 200)}`);
    exercises = r.json.exercises;
    const raw = JSON.stringify(r.json);
    assert(!raw.includes("expected_answer") && !raw.includes("\"solution\"") && !raw.includes("\"hints\""), "fuite du corrigé");
    const list = await A.get("/api/exercises");
    assert(!JSON.stringify(list.json).includes("expected_answer"), "fuite du corrigé dans la liste");
  });

  await test("limite de génération de la formule gratuite (3 max)", async () => {
    const eq = topics.find((x) => x.title === "Équations du premier degré");
    const r = await A.post("/api/exercises", { subjectId: maths.id, topicId: eq.id, difficulty: 1, count: 5 });
    assert(r.status === 402, `reçu ${r.status}`);
  });

  await test("indices progressifs dans l'ordre", async () => {
    const ex = exercises[0];
    const skip = await A.post(`/api/exercises/${ex.id}/hint`, { index: 2 });
    assert(skip.status === 400, `sauter un indice : ${skip.status}`);
    const h = await A.post(`/api/exercises/${ex.id}/hint`, { index: 0 });
    assert(h.status === 200 && h.json.hint.length > 5, JSON.stringify(h.json));
  });

  await test("correction automatique : bonne réponse, puis mauvaise réponse", async () => {
    const good = exercises[0];
    const x = solveEquation(good.statement);
    assert(x !== null, `énoncé non reconnu : ${good.statement}`);
    const r = await A.post(`/api/exercises/${good.id}/answer`, { answer: String(x).replace(".", ","), hintsUsed: 0 });
    assert(r.status === 200 && r.json.attempt.is_correct === true, JSON.stringify(r.json).slice(0, 300));
    assert(r.json.attempt.hints_used === 1, "l'indice consulté doit être compté côté serveur");
    assert(r.json.attempt.score < good.points, "la note doit tenir compte de l'indice");
    assert(r.json.solution.length > 10, "correction détaillée");
    const bad = exercises[1];
    const r2 = await A.post(`/api/exercises/${bad.id}/answer`, { answer: "123456" });
    assert(r2.status === 200 && r2.json.attempt.is_correct === false && r2.json.expected_answer, JSON.stringify(r2.json).slice(0, 300));
  });

  await test("isolation : B ne peut pas accéder aux exercices de A", async () => {
    const ex = exercises[2];
    const h = await B.post(`/api/exercises/${ex.id}/hint`, { index: 0 });
    const a = await B.post(`/api/exercises/${ex.id}/answer`, { answer: "1" });
    assert(h.status === 404 && a.status === 404, `${h.status} / ${a.status}`);
    const list = await B.get("/api/exercises");
    assert(list.json.exercises.length === 0, "B voit des exercices qui ne sont pas les siens");
  });

  await test("protection CSRF : origine étrangère refusée", async () => {
    const r = await A.req("POST", "/api/tutor", { messages: [{ role: "user", content: "Bonjour" }] }, { Origin: "https://attaquant.example" });
    assert(r.status === 403, `reçu ${r.status}`);
  });

  await test("professeur IA : réponse et décompte d'un crédit", async () => {
    const before = (await A.get("/api/usage")).json.usage.used;
    const r = await A.post("/api/tutor", { messages: [{ role: "user", content: "Explique-moi les fonctions en maths comme si j'étais en 3e." }], integrityMode: false });
    assert(r.status === 200 && r.json.reply.length > 20, JSON.stringify(r.json).slice(0, 200));
    assert(r.json.usage.used === before + 1, `crédits ${before} → ${r.json.usage.used}`);
  });

  await test("évaluation : génération (format standard imposé), chronomètre serveur, note sur 20", async () => {
    const eq = topics.find((x) => x.title === "Équations du premier degré");
    const r = await A.post("/api/assessments", { subjectId: maths.id, topicId: eq.id, difficulty: 3, durationMinutes: 90, questionCount: 25 });
    assert(r.status === 200, `${r.status} ${JSON.stringify(r.json)}`);
    assessmentId = r.json.assessment.id;
    const early = await A.post(`/api/assessments/${assessmentId}/submit`, { answers: {} });
    assert(early.status === 400, "rendu sans démarrage doit être refusé");
    const s = await A.post(`/api/assessments/${assessmentId}/start`, {});
    assert(s.status === 200, `démarrage ${s.status}`);
    const page = await A.get(`/app/evaluations/${assessmentId}`);
    const html = String(page.json);
    assert(page.status === 200 && html.includes("Rendre ma copie"), "page de passage de l'évaluation");
    // récupère les questions depuis la page pour répondre correctement à la moitié
    const statements = [...html.matchAll(/(-?\d+)x ([+−]) (\d+) = (-?\d+)/g)];
    assert(statements.length >= 10, `questions trouvées : ${statements.length}`);
    const list = await A.get("/api/assessments");
    const a = list.json.assessments.find((x) => x.id === assessmentId);
    assert(a.questions.length === 10 && a.duration_minutes === 20 && a.difficulty === 2, `format standard imposé (10 q., 20 min) : ${a.questions.length} q., ${a.duration_minutes} min`);
    assert(!JSON.stringify(a).includes("expected_answer"), "sans corrigé");
    const answers = {};
    a.questions.forEach((q, i) => { answers[q.id] = i < 5 ? String(solveEquation(q.statement)) : "999"; });
    const sub = await A.post(`/api/assessments/${assessmentId}/submit`, { answers });
    assert(sub.status === 200 && sub.json.attempt.score_20 === 10, `note : ${JSON.stringify(sub.json)}`);
    const again = await A.post(`/api/assessments/${assessmentId}/submit`, { answers });
    assert(again.status === 400, "double rendu interdit");
    const res = await A.get(`/app/evaluations/${assessmentId}/resultats`);
    assert(res.status === 200 && String(res.json).includes("Correction détaillée"), "page de résultats");
    const other = await B.get(`/app/evaluations/${assessmentId}/resultats`);
    assert([302, 307].includes(other.status), `B ne doit pas voir les résultats de A (${other.status})`);
  });

  await test("tableau de bord : statistiques mises à jour", async () => {
    const html = String((await A.get("/app")).json);
    assert(html.includes("Exercices réalisés") && html.includes(">2<"), "2 exercices réalisés attendus");
    assert(html.includes("10/20") , "moyenne d'entraînement affichée");
  });

  await test("fonctionnalités réservées refusées en formule gratuite (402)", async () => {
    const eq = topics.find((x) => x.title === "Équations du premier degré");
    const sheet = await A.post("/api/sheets", { subjectId: maths.id, topicId: eq.id });
    const adapt = await A.post("/api/plan", { mode: "adaptive" });
    const obj = await A.post("/api/plan/objectives", {});
    assert(sheet.status === 402 && adapt.status === 402 && obj.status === 402, `${sheet.status}/${adapt.status}/${obj.status}`);
  });

  await test("programme : cocher une séance, ajouter, supprimer", async () => {
    const plan = (await A.get("/api/plan")).json;
    const s = plan.sessions.find((x) => x.subject_id);
    const done = await A.patch(`/api/plan/sessions/${s.id}`, { status: "done" });
    assert(done.status === 200 && done.json.completed_at, "séance validée");
    const add = await A.post("/api/plan/sessions", { day_of_week: 7, subject_id: francais.id, minutes: 45, activity: "review" });
    assert(add.status === 200, `ajout ${add.status}`);
    const forbidden = await B.del(`/api/plan/sessions/${add.json.id}`);
    const still = (await A.get("/api/plan")).json.sessions.some((x) => x.id === add.json.id);
    assert(still, `B a pu supprimer une séance de A (${forbidden.status})`);
    const rm = await A.del(`/api/plan/sessions/${add.json.id}`);
    assert(rm.status === 200 && !(await A.get("/api/plan")).json.sessions.some((x) => x.id === add.json.id), "suppression");
  });

  await test("quota : avertissement à 80 % puis blocage à 100 %", async () => {
    let usage = (await A.get("/api/usage")).json.usage;
    assert(usage.quota === 20, `quota gratuit ${usage.quota}`);
    let last;
    while (usage.used < 16) {
      last = await A.post("/api/tutor", { messages: [{ role: "user", content: "Question de test" }] });
      assert(last.status === 200, `appel ${last.status} ${JSON.stringify(last.json)}`);
      usage = (await A.get("/api/usage")).json.usage;
    }
    assert(usage.warning === true && usage.used === 16, `avertissement à 80 % : ${JSON.stringify(usage)}`);
    const html = String((await A.get("/app")).json);
    assert(html.includes("80 %") || html.includes("tes crédits IA ce mois-ci"), "bannière d'avertissement");
    while (usage.used < 20) {
      await A.post("/api/tutor", { messages: [{ role: "user", content: "Question" }] });
      usage = (await A.get("/api/usage")).json.usage;
    }
    const blocked = await A.post("/api/tutor", { messages: [{ role: "user", content: "Encore une" }] });
    assert(blocked.status === 429 && blocked.json.error.code === "QUOTA_EXCEEDED", `${blocked.status} ${JSON.stringify(blocked.json)}`);
    const after = (await A.get("/api/usage")).json.usage.used;
    assert(after === 20, `le refus ne doit pas débiter : ${after}`);
  });

  await test("abonnement (paiement démo) : Expert débloque les fonctionnalités et le quota", async () => {
    const co = await A.post("/api/billing/checkout", { planId: "expert" });
    assert(co.status === 200 && co.json.url.includes("paiement-demo"), JSON.stringify(co.json));
    const ok = await A.post("/api/billing/demo-confirm", { planId: "expert" });
    assert(ok.status === 200 && ok.json.subscription.plan_id === "expert", JSON.stringify(ok.json));
    const u = (await A.get("/api/usage")).json;
    assert(u.plan.id === "expert" && u.usage.quota === 600 && !u.usage.exhausted, JSON.stringify(u.usage));
    const eq = topics.find((x) => x.title === "Équations du premier degré");
    const sheet = await A.post("/api/sheets", { subjectId: maths.id, topicId: eq.id });
    assert(sheet.status === 200 && sheet.json.sheet.content.key_points.length > 0, `fiche ${sheet.status}`);
    const adapt = await A.post("/api/plan", { mode: "adaptive" });
    assert(adapt.status === 200 && adapt.json.plan.generated_by === "adaptive", `adaptatif ${adapt.status}`);
    const ex = await A.post("/api/exercises", { subjectId: maths.id, topicId: eq.id, difficulty: 1, count: 10 });
    assert(ex.status === 200 && ex.json.exercises.length === 10, "10 exercices en Expert");
    const custom = await A.post("/api/assessments", { subjectId: maths.id, topicId: eq.id, difficulty: 3, durationMinutes: 45, questionCount: 15 });
    assert(custom.status === 200, `évaluation personnalisée ${custom.status}`);
    const page = String((await A.get(`/app/evaluations/${custom.json.assessment.id}`)).json);
    assert(/45(<!-- -->)?\s*min/.test(page), "durée personnalisée respectée");
  });

  await test("abonnement : double souscription refusée, changement de formule, résiliation, réactivation", async () => {
    const dup = await A.post("/api/billing/checkout", { planId: "maximum" });
    assert(dup.status === 400, `double souscription ${dup.status}`);
    const ch = await A.post("/api/billing/change", { planId: "maximum" });
    assert(ch.status === 200 && ch.json.subscription.plan_id === "maximum", JSON.stringify(ch.json));
    const obj = await A.post("/api/plan/objectives", {});
    assert(obj.status === 200 && obj.json.sessions.some((s) => s.objective), "objectifs IA (Maximum)");
    const cancel = await A.post("/api/billing/cancel", {});
    assert(cancel.status === 200 && cancel.json.subscription.cancel_at_period_end === true, "résiliation programmée");
    assert((await A.get("/api/usage")).json.plan.id === "maximum", "accès conservé jusqu'à la fin de période");
    const resume = await A.post("/api/billing/resume", {});
    assert(resume.status === 200 && resume.json.subscription.cancel_at_period_end === false, "réactivation");
  });

  await test("webhook Stripe : signature obligatoire", async () => {
    const r = await anon.req("POST", "/api/stripe/webhook", { type: "checkout.session.completed" });
    assert(r.status === 400, `reçu ${r.status}`);
  });

  await test("signalement d'un contenu", async () => {
    const r = await A.post("/api/reports", { targetType: "exercise", targetId: exercises[0].id, reason: "La correction me semble fausse", excerpt: exercises[0].statement });
    assert(r.status === 200, `${r.status}`);
  });

  await test("droits administrateur contrôlés côté serveur", async () => {
    const r = await A.get("/api/admin/users");
    assert(r.status === 403, `élève → admin : ${r.status}`);
    const p = await A.get("/admin");
    assert([302, 307].includes(p.status), `page admin : ${p.status}`);
  });

  let bId;
  await test("administrateur : statistiques, utilisateurs, tarifs, catalogue, signalements", async () => {
    await signup(admin, `admin-e2e@studyia.test`).catch(async () => {
      const r = await admin.post("/api/auth/signin", { email: "admin-e2e@studyia.test", password: PASSWORD });
      assert(r.status === 200, "connexion admin");
    });
    const users = await admin.get(`/api/admin/users?q=${run}`);
    assert(users.status === 200 && users.json.total === 2, `admin users ${users.status} ${JSON.stringify(users.json).slice(0, 200)}`);
    bId = users.json.users.find((u) => u.email === emailB).id;
    const page = await admin.get("/admin");
    assert(page.status === 200 && String(page.json).includes("Utilisateurs"), "tableau de bord admin");
    const plan = await admin.patch("/api/admin/plans/standard", { monthly_ai_quota: 175, stripe_price_id: "price_TEST123" });
    assert(plan.status === 200 && plan.json.plan.monthly_ai_quota === 175, JSON.stringify(plan.json));
    const tarifs = String((await anon.get("/tarifs")).json);
    assert(tarifs.includes("175 crédits IA"), "le quota modifié apparaît sur la page Tarifs");
    await admin.patch("/api/admin/plans/standard", { monthly_ai_quota: 150, stripe_price_id: null });
    const badPrice = await admin.patch("/api/admin/plans/standard", { stripe_price_id: "nimportequoi" });
    assert(badPrice.status === 400, "Price ID invalide refusé");
    const topic = await admin.post("/api/admin/topics", { subject_id: maths.id, level_id: "4e", title: `Chapitre e2e ${run}` });
    assert(topic.status === 200 && topic.json.topic.verification_status === "unverified", "chapitre créé non vérifié");
    const v = await admin.patch(`/api/admin/topics/${topic.json.topic.id}`, { verification_status: "verified" });
    assert(v.json.topic.verification_status === "verified" && v.json.topic.verified_at, "vérification");
    const unit = await admin.post("/api/admin/units", { topic_id: topic.json.topic.id, kind: "skill", title: "Compétence e2e" });
    assert(unit.status === 200, "unité créée");
    await admin.del(`/api/admin/topics/${topic.json.topic.id}`);
    const reports = String((await admin.get("/admin/signalements")).json);
    assert(reports.includes("La correction me semble fausse"), "signalement visible");
    const journal = String((await admin.get("/admin/journal")).json);
    assert(journal.includes("plan.update") && journal.includes("topic.create"), "journal d'audit");
  });

  await test("administrateur : désactivation d'un compte", async () => {
    const r = await admin.patch(`/api/admin/users/${bId}`, { disabled: true });
    assert(r.status === 200 && r.json.user.is_disabled, JSON.stringify(r.json));
    const api = await B.get("/api/usage");
    assert(api.status === 401, `session d'un compte désactivé : ${api.status}`);
    const login = await new Client().post("/api/auth/signin", { email: emailB, password: PASSWORD });
    assert(login.status === 403, `connexion d'un compte désactivé : ${login.status}`);
    await admin.patch(`/api/admin/users/${bId}`, { disabled: false });
  });

  await test("RGPD : export puis suppression définitive du compte", async () => {
    const exp = await A.get("/api/account/export");
    assert(exp.status === 200 && exp.json.profile.email === emailA && exp.json.exercise_attempts.length >= 2, "export");
    const no = await A.del("/api/account", { confirm: "oui" });
    assert(no.status === 400, "confirmation obligatoire");
    const del = await A.del("/api/account", { confirm: "SUPPRIMER" });
    assert(del.status === 200, `suppression ${del.status}`);
    const login = await new Client().post("/api/auth/signin", { email: emailA, password: PASSWORD });
    assert(login.status === 401, `connexion après suppression : ${login.status}`);
    const users = await admin.get(`/api/admin/users?q=${emailA}`);
    assert(users.json.total === 0, "profil supprimé");
  });
}

async function browserSuite() {
  console.log("\n▶ Parcours navigateur (Playwright)");
  const require = createRequire(import.meta.url);
  let chromium, devices;
  try {
    ({ chromium, devices } = require("playwright"));
  } catch {
    console.log("  (Playwright indisponible : parcours navigateur ignoré)");
    return;
  }
  fs.mkdirSync(SHOTS, { recursive: true });
  const browser = await chromium.launch();
  const consoleErrors = [];
  const watch = (page) => page.on("console", (m) => { if (m.type() === "error" && !/favicon|Download the React DevTools/.test(m.text())) consoleErrors.push(`${page.url()} : ${m.text()}`); });

  try {
    const desktop = await browser.newContext({ viewport: { width: 1366, height: 900 }, deviceScaleFactor: 1 });
    const page = await desktop.newPage();
    watch(page);

    await test("page d'accueil : titre, CTA et tarifs", async () => {
      await page.goto(BASE + "/");
      await page.getByRole("heading", { name: /TA RÉUSSITE SCOLAIRE/ }).waitFor();
      assert(await page.getByRole("link", { name: /Construire mon programme/ }).first().isVisible(), "CTA");
      assert((await page.content()).includes("1,00"), "prix Standard 1 €");
      await page.screenshot({ path: path.join(SHOTS, "accueil-desktop.png"), fullPage: true });
    });

    await test("mode sombre", async () => {
      await page.getByRole("button", { name: /mode sombre/i }).first().click();
      assert(await page.evaluate(() => document.documentElement.classList.contains("dark")), "classe dark");
      await page.screenshot({ path: path.join(SHOTS, "accueil-sombre.png") });
      await page.getByRole("button", { name: /mode clair/i }).first().click();
    });

    const email = `eleve-ui-${run}@studyia.test`;
    await test("inscription via le formulaire", async () => {
      await page.goto(BASE + "/inscription");
      await page.fill("#email", email);
      await page.fill("#password", PASSWORD);
      await page.getByRole("checkbox").nth(0).check();
      await page.getByRole("checkbox").nth(1).check();
      await page.getByRole("button", { name: "Créer mon compte" }).click();
      await page.waitForURL("**/onboarding");
    });

    await test("questionnaire en 7 étapes → « TON PROGRAMME PERSONNALISÉ EST PRÊT ! »", async () => {
      await page.getByRole("button", { name: /Lycée/ }).click();
      await page.getByRole("button", { name: "Continuer" }).click();
      await page.getByRole("button", { name: "Première" }).click();
      await page.getByRole("button", { name: "Continuer" }).click();
      await page.getByRole("button", { name: "Continuer" }).click(); // moyenne actuelle (11 par défaut)
      await page.getByRole("button", { name: "Continuer" }).click(); // objectif
      await page.getByRole("button", { name: /1 h 30/ }).click();
      await page.getByRole("button", { name: "Continuer" }).click();
      await page.getByRole("button", { name: /Mathématiques/ }).click();
      await page.getByRole("button", { name: /^SES/ }).click();
      await page.getByRole("button", { name: "Continuer" }).click();
      await page.getByRole("button", { name: "Second degré" }).click();
      await page.fill("#name", "Sam");
      await page.screenshot({ path: path.join(SHOTS, "questionnaire-difficultes.png") });
      await page.getByRole("button", { name: "Construire mon programme" }).click();
      await page.getByText("TON PROGRAMME PERSONNALISÉ EST PRÊT !").waitFor();
      await page.screenshot({ path: path.join(SHOTS, "programme-pret.png"), fullPage: true });
      await page.getByRole("button", { name: /Découvrir mon tableau de bord/ }).click();
      await page.waitForURL("**/app");
      await page.getByRole("heading", { name: /Bonjour Sam/ }).waitFor();
    });

    await test("exercices via l'interface : générer, indice, répondre", async () => {
      await page.goto(BASE + "/app/exercices");
      await page.selectOption("#topic", { label: "Second degré" });
      await page.getByRole("button", { name: "Générer" }).click();
      await page.getByText("Exercice 1").waitFor();
      await page.getByRole("button", { name: /Indice \(1\/3\)/ }).first().click();
      await page.getByText("Indice 1 :").first().waitFor();
      await page.getByLabel("Ta réponse").first().fill("4");
      await page.getByRole("button", { name: "Valider ma réponse" }).first().click();
      await page.getByText("Correction détaillée").first().waitFor();
      await page.screenshot({ path: path.join(SHOTS, "exercices.png"), fullPage: true });
    });

    await test("professeur IA via l'interface", async () => {
      await page.goto(BASE + "/app/professeur");
      await page.getByRole("button", { name: /dissertation/ }).click();
      await page.locator(".prose-chat").first().waitFor();
      await page.screenshot({ path: path.join(SHOTS, "professeur.png") });
    });

    await test("évaluation via l'interface : chronomètre, copie, résultats", async () => {
      await page.goto(BASE + "/app/evaluations");
      await page.getByRole("button", { name: /Générer l'évaluation/ }).click();
      await page.waitForURL(/\/app\/evaluations\/[0-9a-f-]+$/);
      await page.getByRole("button", { name: "Commencer" }).click();
      await page.getByRole("timer").waitFor();
      const inputs = page.getByLabel(/Réponse \d+/);
      const n = await inputs.count();
      for (let i = 0; i < n; i++) await inputs.nth(i).fill("1");
      await page.screenshot({ path: path.join(SHOTS, "evaluation.png") });
      await page.getByRole("button", { name: "Rendre ma copie" }).click();
      await page.waitForURL(/resultats$/);
      await page.getByText("/ 20", { exact: true }).waitFor();
      await page.screenshot({ path: path.join(SHOTS, "resultats.png"), fullPage: true });
    });

    await test("tableau de bord avec graphiques", async () => {
      await page.goto(BASE + "/app");
      await page.locator(".recharts-surface").first().waitFor();
      await page.screenshot({ path: path.join(SHOTS, "dashboard-desktop.png"), fullPage: true });
    });

    await test("abonnement : parcours de paiement de démonstration", async () => {
      await page.goto(BASE + "/app/abonnement");
      await page.getByRole("button", { name: "Souscrire Standard" }).click();
      await page.waitForURL("**/paiement-demo?plan=standard");
      await page.getByRole("button", { name: "Simuler le paiement" }).click();
      await page.waitForURL("**/app/abonnement");
      await page.getByText("Abonnement de démonstration actif").waitFor();
      await page.screenshot({ path: path.join(SHOTS, "abonnement.png"), fullPage: true });
    });
    await desktop.close();

    const mobile = await browser.newContext({ ...devices["iPhone 13"] });
    const m = await mobile.newPage();
    watch(m);
    await test("mobile : accueil sans débordement horizontal", async () => {
      await m.goto(BASE + "/");
      const overflow = await m.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
      assert(overflow <= 1, `débordement de ${overflow}px`);
      await m.screenshot({ path: path.join(SHOTS, "accueil-mobile.png"), fullPage: true });
    });
    await test("mobile : connexion, navigation basse, tableau de bord", async () => {
      await m.goto(BASE + "/connexion");
      await m.fill("#email", email);
      await m.fill("#password", PASSWORD);
      await m.getByRole("button", { name: "Se connecter" }).click();
      await m.waitForURL("**/app");
      const nav = m.getByRole("navigation", { name: "Navigation mobile" });
      assert(await nav.isVisible(), "navigation mobile visible");
      for (const p of ["/app", "/app/programme", "/app/exercices", "/app/evaluations", "/app/professeur", "/app/abonnement", "/app/compte", "/app/fiches", "/app/progression"]) {
        await m.goto(BASE + p);
        const overflow = await m.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
        assert(overflow <= 1, `${p} : débordement de ${overflow}px`);
      }
      await m.goto(BASE + "/app");
      await m.screenshot({ path: path.join(SHOTS, "dashboard-mobile.png"), fullPage: true });
      await m.goto(BASE + "/app/programme");
      await m.screenshot({ path: path.join(SHOTS, "programme-mobile.png"), fullPage: true });
    });
    await mobile.close();

    await test("aucune erreur JavaScript dans la console", async () => {
      assert(consoleErrors.length === 0, consoleErrors.slice(0, 5).join("\n"));
    });
  } finally {
    await browser.close();
  }
}

await apiSuite();
if (!process.env.SKIP_BROWSER) await browserSuite();
console.log(`\n${passed} test(s) réussi(s), ${failures.length} échec(s).`);
process.exit(failures.length ? 1 : 0);
