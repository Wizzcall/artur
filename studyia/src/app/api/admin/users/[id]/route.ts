import { z } from "zod";
import { adminRoute, parseBody } from "@/server/api";
import { setUserDisabled, setUserRole } from "@/server/services/admin";

const schema = z.object({ disabled: z.boolean().optional(), role: z.enum(["student", "admin"]).optional() });

export const PATCH = adminRoute(async (req, { profile }, params) => {
  const id = z.uuid().parse(params.id);
  const body = await parseBody(req, schema);
  let row = null;
  if (body.disabled !== undefined) row = await setUserDisabled(profile, id, body.disabled);
  if (body.role) row = await setUserRole(profile, id, body.role);
  return { user: row };
});
