import { parseBody, userRoute } from "@/server/api";
import { profileUpdateSchema } from "@/lib/validation";
import { serviceDb } from "@/server/db";
import type { Profile } from "@/lib/types";

export const PATCH = userRoute(async (req, { profile }) => {
  const b = await parseBody(req, profileUpdateSchema);
  const patch: Partial<Profile> = { updated_at: new Date().toISOString() };
  if (b.displayName !== undefined) patch.display_name = b.displayName?.trim() || null;
  if (b.currentAverage !== undefined) patch.current_average = b.currentAverage;
  if (b.targetAverage !== undefined) patch.target_average = b.targetAverage;
  if (b.dailyMinutes !== undefined) patch.daily_minutes = b.dailyMinutes;
  if (b.studyDays !== undefined) patch.study_days = [...new Set(b.studyDays)].sort();
  const [row] = await serviceDb().update<Profile>("profiles", { eq: { id: profile.id } }, patch);
  return { profile: row };
});
