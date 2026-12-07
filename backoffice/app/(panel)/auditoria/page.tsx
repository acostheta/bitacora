import { Alert } from "@/components/ui/alert";
import { EmptyState } from "@/components/ui/empty-state";
import { PageHeader } from "@/components/ui/page-header";
import {
  Table,
  TableWrap,
  TBody,
  TD,
  TH,
  THead,
  TR,
} from "@/components/ui/table";
import { listAuditEntries } from "@/features/auditoria/queries";
import { requireAdmin } from "@/lib/auth/session";
import { formatDateTime } from "@/lib/utils";

export const metadata = { title: "Auditoría" };

const ACCIONES: Record<string, string> = {
  "usuario.crear": "Alta de usuario",
  "usuario.actualizar": "Actualización de usuario",
  "usuario.actualizar_adulto": "Actualización por adulto",
  "usuario.reset_password": "Reset de contraseña",
  "subgrupo.crear": "Alta de subgrupo",
  "subgrupo.actualizar": "Actualización de subgrupo",
  "subgrupo.eliminar": "Baja de subgrupo",
  "etapa.crear": "Alta de etapa",
  "etapa.actualizar": "Actualización de etapa",
  "etapa.eliminar": "Baja de etapa",
  "prueba.crear": "Alta de prueba",
  "prueba.actualizar": "Actualización de prueba",
  "prueba.eliminar": "Baja de prueba",
};

function resumen(detalle: Record<string, unknown>) {
  const text = JSON.stringify(detalle);
  return text.length > 140 ? `${text.slice(0, 140)}…` : text;
}

export default async function AuditoriaPage() {
  await requireAdmin();
  const { rows, available } = await listAuditEntries();

  return (
    <div className="space-y-6">
      <PageHeader
        title="Auditoría"
        description="Últimas 100 acciones sensibles del backoffice. Solo los administradores pueden ver este registro."
      />

      {!available ? (
        <Alert tone="info">
          La tabla de auditoría todavía no existe. Aplicá la migración
          <code className="mx-1 rounded bg-white/60 px-1">
            supabase/migrations/0011_admin_audit.sql
          </code>
          para empezar a registrar acciones.
        </Alert>
      ) : null}

      {rows.length === 0 ? (
        <EmptyState
          title="Sin acciones registradas"
          description="Las altas, cambios de rol y resets de contraseña van a aparecer aquí."
        />
      ) : (
        <TableWrap>
          <Table>
            <THead>
              <TR>
                <TH>Fecha</TH>
                <TH>Actor</TH>
                <TH>Acción</TH>
                <TH>Entidad</TH>
                <TH>Detalle</TH>
              </TR>
            </THead>
            <TBody>
              {rows.map((row) => (
                <TR key={row.id}>
                  <TD className="whitespace-nowrap text-muted-foreground">
                    {formatDateTime(row.created_at)}
                  </TD>
                  <TD className="text-muted-foreground">
                    {row.actor_email ?? row.actor_id ?? "—"}
                  </TD>
                  <TD className="font-medium">
                    {ACCIONES[row.accion] ?? row.accion}
                  </TD>
                  <TD className="text-muted-foreground">
                    {row.entidad}
                    {row.entidad_id ? (
                      <span className="block font-mono text-[11px]">
                        {row.entidad_id.slice(0, 8)}…
                      </span>
                    ) : null}
                  </TD>
                  <TD>
                    <code className="block max-w-md truncate text-xs text-muted-foreground">
                      {resumen(row.detalle ?? {})}
                    </code>
                  </TD>
                </TR>
              ))}
            </TBody>
          </Table>
        </TableWrap>
      )}
    </div>
  );
}
