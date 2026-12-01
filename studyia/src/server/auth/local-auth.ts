import "server-only";
import { createHmac, randomBytes, randomUUID, scryptSync, timingSafeEqual } from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { env } from "@/lib/env";
import { localStore } from "@/server/db/local-store";

/** Authentification locale (mode développement sans Supabase). Mots de passe hachés avec scrypt. */

export const LOCAL_SESSION_COOKIE = "studyia_session";
const SESSION_TTL_SECONDS = 60 * 60 * 24 * 7;

interface LocalAuthUser {
  id: string;
  email: string;
  password_hash: string;
  created_at: string;
}

function secret(): string {
  if (env.sessionSecret) return env.sessionSecret;
  const file = path.resolve(path.dirname(env.localDataFile), "session-secret");
  if (!fs.existsSync(file)) {
    fs.mkdirSync(path.dirname(file), { recursive: true });
    fs.writeFileSync(file, randomBytes(32).toString("hex"), { mode: 0o600 });
  }
  return fs.readFileSync(file, "utf8").trim();
}

const SCRYPT = { N: 16384, r: 8, p: 1 };

export function hashPassword(password: string): string {
  const salt = randomBytes(16);
  const hash = scryptSync(password, salt, 64, SCRYPT);
  return ["scrypt", salt.toString("hex"), hash.toString("hex")].join(":");
}

export function verifyPassword(password: string, stored: string): boolean {
  const [algo, saltHex, hashHex] = stored.split(":");
  if (algo !== "scrypt" || !saltHex || !hashHex) return false;
  const expected = Buffer.from(hashHex, "hex");
  const actual = scryptSync(password, Buffer.from(saltHex, "hex"), expected.length, SCRYPT);
  return timingSafeEqual(expected, actual);
}

function users(): LocalAuthUser[] {
  return localStore().table("local_auth_users") as unknown as LocalAuthUser[];
}

export function localSignUp(email: string, password: string): { id: string; email: string } {
  const normalized = email.trim().toLowerCase();
  if (users().some((u) => u.email === normalized)) throw new Error("EMAIL_TAKEN");
  const user = {
    id: randomUUID(),
    email: normalized,
    password_hash: hashPassword(password),
    created_at: new Date().toISOString(),
  };
  users().push(user);
  localStore().persist();
  return { id: user.id, email: user.email };
}

export function localSignIn(email: string, password: string): { id: string; email: string } | null {
  const u = users().find((x) => x.email === email.trim().toLowerCase());
  if (!u || !verifyPassword(password, u.password_hash)) return null;
  return { id: u.id, email: u.email };
}

export function localDeleteUser(id: string) {
  const s = localStore();
  s.data["local_auth_users"] = users().filter((u) => u.id !== id) as never;
  s.persist();
}

export function signSession(userId: string): string {
  const payload = Buffer.from(
    JSON.stringify({ uid: userId, exp: Math.floor(Date.now() / 1000) + SESSION_TTL_SECONDS, n: randomUUID() }),
  ).toString("base64url");
  const sig = createHmac("sha256", secret()).update(payload).digest("base64url");
  return `${payload}.${sig}`;
}

export function verifySession(token: string | undefined): string | null {
  if (!token) return null;
  const [payload, sig] = token.split(".");
  if (!payload || !sig) return null;
  const expected = createHmac("sha256", secret()).update(payload).digest("base64url");
  const a = Buffer.from(sig);
  const b = Buffer.from(expected);
  if (a.length !== b.length || !timingSafeEqual(a, b)) return null;
  try {
    const data = JSON.parse(Buffer.from(payload, "base64url").toString());
    if (typeof data.uid !== "string" || data.exp < Date.now() / 1000) return null;
    if (!users().some((u) => u.id === data.uid)) return null;
    return data.uid;
  } catch {
    return null;
  }
}

export const sessionCookieOptions = {
  httpOnly: true,
  sameSite: "lax" as const,
  secure: env.isProduction,
  path: "/",
  maxAge: SESSION_TTL_SECONDS,
};
