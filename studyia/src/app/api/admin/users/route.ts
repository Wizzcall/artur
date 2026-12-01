import { adminRoute } from "@/server/api";
import { listUsers } from "@/server/services/admin";

export const GET = adminRoute(async (req) => {
  const u = new URL(req.url);
  return listUsers({ q: u.searchParams.get("q")?.slice(0, 100) || undefined, page: Number(u.searchParams.get("page") ?? 1) });
});
