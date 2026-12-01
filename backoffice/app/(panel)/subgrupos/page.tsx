import Link from "next/link";
import { Plus } from "lucide-react";

import { Alert } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";
import { buttonClasses } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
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
import { SubgrupoForm } from "@/features/subgrupos/components/subgrupo-form";
import {
  allowedSubgrupoRama,
  canManageSubgrupos,
  listSubgrupos,
  subgrupoCount,
} from "@/features/subgrupos/queries";
import { requireStaff } from "@/lib/auth/session";
import { RAMA_LABEL, TIPO_SUBGRUPO_LABEL } from "@/lib/types";
import { formatDate } from "@/lib/utils";

export const metadata = { title: "Subgrupos" };

export default async function SubgruposPage({
  searchParams,
}: {
  searchParams: Promise<{ ok?: string; error?: string }>;
}) {
  const { profile } = await requireStaff();
  const params = await searchParams;
  const subgrupos = await listSubgrupos(profile);
  const canManage = canManageSubgrupos(profile);
  const allowedRama = allowedSubgrupoRama(profile);

  return (
    <div className="space-y-6">
      <PageHeader
        title="Subgrupos"
        description="Patrullas de Tropa y equipos de Comunidad. Manada y Clan no usan subgrupos."
      />

      {params.ok ? <Alert tone="success">Operación realizada.</Alert> : null}
      {params.error ? <Alert tone="error">{params.error}</Alert> : null}

      {canManage ? (
        <Card>
          <CardHeader>
            <CardTitle>Nuevo subgrupo</CardTitle>
            <CardDescription>
              El tipo se define por la rama: Tropa usa patrullas y Comunidad
              equipos.
            </CardDescription>
          </CardHeader>
          <CardContent>
            <SubgrupoForm mode="create" allowedRama={allowedRama} />
          </CardContent>
        </Card>
      ) : (
        <Alert tone="info">
          Tu rama no admite subgrupos. Solo Tropa y Comunidad los utilizan.
        </Alert>
      )}

      {subgrupos.length === 0 ? (
        <EmptyState
          title="Todavía no hay subgrupos"
          description={
            canManage
              ? "Creá la primera patrulla o equipo con el formulario de arriba."
              : "Cuando existan subgrupos de tu rama van a aparecer acá."
          }
        />
      ) : (
        <TableWrap>
          <Table>
            <THead>
              <TR>
                <TH>Nombre</TH>
                <TH>Tipo</TH>
                <TH>Rama</TH>
                <TH>Jóvenes</TH>
                <TH>Alta</TH>
                <TH className="text-right">Acciones</TH>
              </TR>
            </THead>
            <TBody>
              {subgrupos.map((subgrupo) => (
                <TR key={subgrupo.id}>
                  <TD className="font-medium">{subgrupo.nombre}</TD>
                  <TD>
                    <Badge tone="neutral">
                      {TIPO_SUBGRUPO_LABEL[subgrupo.tipo]}
                    </Badge>
                  </TD>
                  <TD className="text-muted-foreground">
                    {RAMA_LABEL[subgrupo.rama]}
                  </TD>
                  <TD className="tabular-nums">{subgrupoCount(subgrupo)}</TD>
                  <TD className="whitespace-nowrap text-muted-foreground">
                    {formatDate(subgrupo.created_at)}
                  </TD>
                  <TD className="text-right">
                    <Link
                      href={`/subgrupos/${subgrupo.id}`}
                      className={buttonClasses({ variant: "outline", size: "sm" })}
                    >
                      Editar
                    </Link>
                  </TD>
                </TR>
              ))}
            </TBody>
          </Table>
        </TableWrap>
      )}

      {canManage ? (
        <p className="flex items-center gap-1 text-xs text-muted-foreground">
          <Plus className="h-3 w-3" />
          Los jóvenes se asignan al subgrupo desde la ficha de cada usuario.
        </p>
      ) : null}
    </div>
  );
}
