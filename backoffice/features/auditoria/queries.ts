import "server-only";

import { createClient } from "@/lib/supabase/server";
import type { AuditEntry } from "@/lib/types";

export async function listAuditEntries(): Promise<{
  rows: AuditEntry[];
  available: boolean;
}> {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("admin_audit_log")
    .select(
      "id, actor_id, actor_email, accion, entidad, entidad_id, detalle, created_at",
    )
    .order("created_at", { ascending: false })
    .limit(100);

  if (error) {
    return { rows: [], available: false };
  }

  return { rows: (data ?? []) as AuditEntry[], available: true };
}
