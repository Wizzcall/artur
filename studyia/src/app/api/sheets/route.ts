import { parseBody, rateLimit, userRoute } from "@/server/api";
import { sheetRequestSchema } from "@/lib/validation";
import { createRevisionSheet } from "@/server/services/misc";

export const POST = userRoute(async (req, { profile }) => {
  rateLimit(`ai:${profile.id}`);
  const { subjectId, topicId } = await parseBody(req, sheetRequestSchema);
  return { sheet: await createRevisionSheet(profile, subjectId, topicId) };
});
