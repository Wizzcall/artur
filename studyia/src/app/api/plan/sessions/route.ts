import { parseBody, userRoute } from "@/server/api";
import { sessionCreateSchema } from "@/lib/validation";
import { addSession } from "@/server/services/study-plan";

export const POST = userRoute(async (req, { profile }) => addSession(profile.id, await parseBody(req, sessionCreateSchema)));
