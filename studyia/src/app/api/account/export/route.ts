import { NextResponse } from "next/server";
import { userRoute } from "@/server/api";
import { exportUserData } from "@/server/services/account";

export const GET = userRoute(async (_req, { profile }) => {
  const data = await exportUserData(profile);
  return new NextResponse(JSON.stringify(data, null, 2), {
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Content-Disposition": `attachment; filename="studyia-mes-donnees-${new Date().toISOString().slice(0, 10)}.json"`,
      "Cache-Control": "no-store",
    },
  });
});
