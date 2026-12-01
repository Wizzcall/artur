import type { Metadata } from "next";
import { requirePageUser } from "@/server/auth";
import { listRevisionSheets } from "@/server/services/misc";
import { getEntitlements } from "@/server/services/subscriptions";
import { pickerData } from "@/server/services/page-data";
import { PageHeader } from "@/components/ui";
import { SheetsWorkspace } from "./sheets";

export const metadata: Metadata = { title: "Fiches de révision" };

export default async function SheetsPage() {
  const { profile } = await requirePageUser();
  const [sheets, ent, picker] = await Promise.all([listRevisionSheets(profile.id), getEntitlements(profile.id), pickerData(profile)]);
  return (
    <>
      <PageHeader title="Fiches de révision" subtitle="L'essentiel d'un chapitre : points clés, définitions, exemple corrigé, pièges à éviter et mini-quiz." />
      <SheetsWorkspace {...picker} sheets={sheets} enabled={ent.features.revision_sheets} />
    </>
  );
}
