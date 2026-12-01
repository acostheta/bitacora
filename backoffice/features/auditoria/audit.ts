import "server-only";

import { createAdminClient } from "@/lib/supabase/admin";
import type { Profile } from "@/lib/types";

export type AuditInput = {
  actor: Pick<Profile, "id" | "email">;
  accion: string;
  entidad: string;
  entidadId?: string | null;
  detalle?: Record<string, unknown>;
};

/**
 * Registro best-effort. Si la migración 0011 todavía no se aplicó,
 * la acción principal no se bloquea.
 */
export async function recordAudit({
  actor,
  accion,
  entidad,
  entidadId = null,
  detalle = {},
}: AuditInput) {
  try {
    const admin = createAdminClient();
    await admin.from("admin_audit_log").insert({
      actor_id: actor.id,
      actor_email: actor.email,
      accion,
      entidad,
      entidad_id: entidadId,
      detalle,
    });
  } catch {
    // Sin auditoría no se interrumpe la operación.
  }
}
