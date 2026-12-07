import Link from "next/link";
import { notFound } from "next/navigation";
import { ArrowLeft, Search } from "lucide-react";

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
import { Input } from "@/components/ui/input";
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
import { listClanActividades } from "@/features/catalogo/queries";
import { requireStaff } from "@/lib/auth/session";
import { TIPO_PRUEBA_LABEL, type ClanActividad } from "@/lib/types";

export const metadata = { title: "Actividades de Clan" };

export default async function ActividadesClanPage({
  params,
  searchParams,
}: {
  params: Promise<{ rama: string }>;
  searchParams: Promise<{ q?: string }>;
}) {
  const { profile } = await requireStaff();
  const { rama } = await params;
  const { q } = await searchParams;

  if (rama !== "clan") notFound();
  if (profile.rol === "adulto" && profile.rama !== "clan") notFound();

  const actividades = await listClanActividades(q ?? "");
  const groups = groupActividades(actividades);

  return (
    <div className="space-y-6">
      <PageHeader
        title="Actividades de Clan"
        description="Catálogo compartido de 3 áreas y 17 subáreas. Las etapas de Clan definen cuotas sobre estas actividades."
        actions={
          <Link
            href="/catalogo/clan"
            className={buttonClasses({ variant: "outline", size: "sm" })}
          >
            <ArrowLeft className="h-4 w-4" />
            Volver
          </Link>
        }
      />

      <form
        action="/catalogo/clan/actividades"
        className="flex flex-col gap-2 rounded-xl border border-border bg-card p-4 sm:flex-row"
      >
        <div className="relative flex-1">
          <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
          <Input
            name="q"
            defaultValue={q ?? ""}
            placeholder="Buscar por actividad, área o subárea"
            className="pl-9"
          />
        </div>
        <button type="submit" className={buttonClasses()}>
          Buscar
        </button>
        <Link
          href="/catalogo/clan/actividades"
          className={buttonClasses({ variant: "ghost" })}
        >
          Limpiar
        </Link>
      </form>

      <p className="text-xs text-muted-foreground">
        {actividades.length} actividades
        {q ? ` para “${q}”` : ""}. Solo lectura.
      </p>

      {actividades.length === 0 ? (
        <EmptyState
          title="No hay actividades"
          description="Prueba con otra búsqueda o limpiá el filtro."
        />
      ) : (
        <div className="space-y-6">
          {Array.from(groups.entries()).map(([area, subareas]) => (
            <Card key={area}>
              <CardHeader>
                <CardTitle>{area}</CardTitle>
                <CardDescription>
                  {Array.from(subareas.values()).reduce(
                    (total, items) => total + items.length,
                    0,
                  )}{" "}
                  actividades
                </CardDescription>
              </CardHeader>
              <CardContent className="space-y-6">
                {Array.from(subareas.entries()).map(([subarea, items]) => (
                  <section key={subarea} className="space-y-2">
                    <h3 className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                      {subarea}
                    </h3>
                    <TableWrap>
                      <Table>
                        <THead>
                          <TR>
                            <TH className="w-16">Orden</TH>
                            <TH>Actividad</TH>
                            <TH>Descripción</TH>
                            <TH>Tipo</TH>
                          </TR>
                        </THead>
                        <TBody>
                          {items.map((actividad) => (
                            <TR key={actividad.id}>
                              <TD className="tabular-nums text-muted-foreground">
                                {actividad.orden}
                              </TD>
                              <TD className="font-medium">{actividad.nombre}</TD>
                              <TD className="max-w-2xl text-muted-foreground">
                                {actividad.descripcion}
                              </TD>
                              <TD>
                                <Badge
                                  tone={
                                    actividad.tipo === "basico"
                                      ? "brand"
                                      : "neutral"
                                  }
                                >
                                  {TIPO_PRUEBA_LABEL[actividad.tipo]}
                                </Badge>
                              </TD>
                            </TR>
                          ))}
                        </TBody>
                      </Table>
                    </TableWrap>
                  </section>
                ))}
              </CardContent>
            </Card>
          ))}
        </div>
      )}
    </div>
  );
}

function groupActividades(actividades: ClanActividad[]) {
  const areas = new Map<string, Map<string, ClanActividad[]>>();

  for (const actividad of actividades) {
    const subareas = areas.get(actividad.area) ?? new Map<string, ClanActividad[]>();
    const items = subareas.get(actividad.subarea) ?? [];
    items.push(actividad);
    subareas.set(actividad.subarea, items);
    areas.set(actividad.area, subareas);
  }

  return areas;
}
