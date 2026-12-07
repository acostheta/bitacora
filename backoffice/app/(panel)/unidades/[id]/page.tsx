import Link from "next/link";
import { notFound } from "next/navigation";
import { ArrowLeft, Building2, Lock, Users } from "lucide-react";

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
import { DeleteEquipoForm, DeleteUnidadForm } from "@/features/unidades/components/delete-forms";
import { EquipoForm } from "@/features/unidades/components/equipo-form";
import { UnidadForm } from "@/features/unidades/components/unidad-form";
import {
  contarMiembrosEquipo,
  getUnidad,
  listEquipos,
  listMiembros,
} from "@/features/unidades/queries";
import { requireUnitManager } from "@/lib/auth/session";
import {
  RAMA_LABEL,
  ROL_LABEL,
  TIPO_SUBGRUPO_LABEL,
  liderLabel,
} from "@/lib/types";
import { fullName } from "@/lib/utils";

export default async function UnidadDetailPage({
  params,
  searchParams,
}: {
  params: Promise<{ id: string }>;
  searchParams: Promise<{ ok?: string; error?: string }>;
}) {
  const { profile: actor } = await requireUnitManager();
  const { id } = await params;
  const messages = await searchParams;

  const unidad = await getUnidad(id, actor);
  if (!unidad) notFound();

  const [equipos, miembros] = await Promise.all([
    listEquipos(unidad.id),
    listMiembros(unidad.id),
  ]);

  const esAdmin = actor.rol === "admin";
  const puedeEditarUnidad = esAdmin && !unidad.es_staff;
  const puedeGestionarEquipos = esAdmin || actor.unidad_id === unidad.id;

  return (
    <div className="space-y-6">
      <PageHeader
        title={unidad.nombre}
        description={[
          unidad.es_staff
            ? "Unidad privada de administración"
            : unidad.tipo
              ? RAMA_LABEL[unidad.tipo]
              : "Sin tipo",
          `${equipos.length} equipos`,
          `${miembros.length} miembros`,
        ].join(" · ")}
        actions={
          <Link
            href="/unidades"
            className={buttonClasses({ variant: "outline", size: "sm" })}
          >
            <ArrowLeft className="h-4 w-4" />
            Volver
          </Link>
        }
      />

      {messages.ok ? <Alert tone="success">Operación realizada.</Alert> : null}
      {messages.error ? <Alert tone="error">{messages.error}</Alert> : null}

      {unidad.es_staff ? (
        <Alert tone="info">
          Staff es una unidad privada. Solo el admin la ve y administra. Los
          perfiles sin rama se asignan aquí.
        </Alert>
      ) : null}

      <div className="grid gap-4 lg:grid-cols-[1fr_320px]">
        <Card>
          <CardHeader>
            <CardTitle className="flex items-center gap-2">
              <Building2 className="h-4 w-4" />
              Datos de la unidad
            </CardTitle>
            <CardDescription>
              {puedeEditarUnidad
                ? "El tipo queda fijo; puedes cambiar el nombre."
                : "La edición del nombre está reservada al admin."}
            </CardDescription>
          </CardHeader>
          <CardContent>
            {puedeEditarUnidad ? (
              <UnidadForm mode="edit" unidad={unidad} />
            ) : (
              <dl className="space-y-2 text-sm">
                <div className="flex justify-between gap-3">
                  <dt className="text-muted-foreground">Tipo</dt>
                  <dd className="font-medium">
                    {unidad.es_staff
                      ? "Staff"
                      : unidad.tipo
                        ? RAMA_LABEL[unidad.tipo]
                        : "—"}
                  </dd>
                </div>
                <div className="flex justify-between gap-3">
                  <dt className="text-muted-foreground">Miembros</dt>
                  <dd className="font-medium tabular-nums">{miembros.length}</dd>
                </div>
                <div className="flex justify-between gap-3">
                  <dt className="text-muted-foreground">Equipos</dt>
                  <dd className="font-medium tabular-nums">{equipos.length}</dd>
                </div>
              </dl>
            )}
          </CardContent>
        </Card>

        {esAdmin && !unidad.es_staff ? (
          <Card className="h-fit">
            <CardHeader>
              <CardTitle>Zona de riesgo</CardTitle>
              <CardDescription>
                Solo se puede eliminar una unidad sin miembros.
              </CardDescription>
            </CardHeader>
            <CardContent>
              <DeleteUnidadForm id={unidad.id} />
            </CardContent>
          </Card>
        ) : null}
      </div>

      <Card>
        <CardHeader className="flex-row items-start justify-between gap-3 space-y-0">
          <div className="space-y-1">
            <CardTitle>Pequeños equipos</CardTitle>
            <CardDescription>
              El equipo “Sin asignar” recibe a los jóvenes cuando se elimina
              otro equipo.
            </CardDescription>
          </div>
          {unidad.es_staff ? <Lock className="h-4 w-4 text-muted-foreground" /> : null}
        </CardHeader>
        <CardContent className="space-y-3">
          {equipos.length === 0 ? (
            <EmptyState
              title="Sin equipos"
              description="Crea el primer pequeño equipo de la unidad."
            />
          ) : (
            <div className="space-y-2">
              {equipos.map((equipo) => (
                <div
                  key={equipo.id}
                  className="rounded-lg border border-border p-3"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="font-medium">{equipo.nombre}</span>
                      <Badge tone={equipo.es_sin_asignar ? "warning" : "neutral"}>
                        {equipo.es_sin_asignar
                          ? "Sin asignar"
                          : TIPO_SUBGRUPO_LABEL[equipo.tipo]}
                      </Badge>
                      <span className="flex items-center gap-1 text-xs text-muted-foreground">
                        <Users className="h-3 w-3" />
                        {contarMiembrosEquipo(equipo)}
                      </span>
                    </div>
                    {equipo.es_sin_asignar ? (
                      <Badge tone="neutral">Protegido</Badge>
                    ) : (
                      <details className="w-full sm:w-auto">
                        <summary className="cursor-pointer text-xs font-medium text-primary">
                          Editar
                        </summary>
                        <div className="mt-3 space-y-3 border-t border-border pt-3">
                          <EquipoForm
                            mode="edit"
                            unidadId={unidad.id}
                            equipo={equipo}
                          />
                          <DeleteEquipoForm
                            id={equipo.id}
                            nombre={equipo.nombre}
                          />
                        </div>
                      </details>
                    )}
                  </div>
                </div>
              ))}
            </div>
          )}

          {puedeGestionarEquipos ? (
            <div className="border-t border-border pt-4">
              <EquipoForm mode="create" unidadId={unidad.id} />
            </div>
          ) : null}
        </CardContent>
      </Card>

      <Card>
        <CardHeader>
          <CardTitle>Miembros</CardTitle>
          <CardDescription>
            {esAdmin
              ? "Adultos y jóvenes de la unidad."
              : "Jóvenes de tu unidad."}
          </CardDescription>
        </CardHeader>
        <CardContent>
          {miembros.length === 0 ? (
            <EmptyState
              title="Sin miembros"
              description="Asigna usuarios a esta unidad desde la ficha de cada usuario."
            />
          ) : (
            <TableWrap>
              <Table>
                <THead>
                  <TR>
                    <TH>Nombre</TH>
                    <TH>Rol</TH>
                    <TH>Equipo</TH>
                    <TH>Estado</TH>
                    <TH className="text-right">Acciones</TH>
                  </TR>
                </THead>
                <TBody>
                  {miembros.map((miembro) => (
                    <TR key={miembro.id}>
                      <TD>
                        <p className="font-medium">{fullName(miembro)}</p>
                        <p className="text-xs text-muted-foreground">
                          {miembro.email}
                        </p>
                      </TD>
                      <TD>
                        <div className="flex flex-wrap gap-1">
                          <Badge tone={miembro.rol === "joven" ? "neutral" : "brand"}>
                            {ROL_LABEL[miembro.rol]}
                          </Badge>
                          {miembro.rol === "joven" && miembro.es_lider ? (
                            <Badge tone="info">
                              {liderLabel(unidad.tipo)}
                            </Badge>
                          ) : null}
                        </div>
                      </TD>
                      <TD className="text-muted-foreground">
                        {miembro.subgrupo?.nombre ?? "—"}
                      </TD>
                      <TD>
                        <Badge tone={miembro.activo ? "success" : "warning"}>
                          {miembro.activo ? "Activo" : "Inactivo"}
                        </Badge>
                      </TD>
                      <TD className="text-right">
                        {miembro.rol === "joven" ? (
                          <Link
                            href={`/usuarios/${miembro.id}/ficha`}
                            className={buttonClasses({
                              variant: "outline",
                              size: "sm",
                            })}
                          >
                            Ficha
                          </Link>
                        ) : esAdmin ? (
                          <Link
                            href={`/usuarios/${miembro.id}`}
                            className={buttonClasses({
                              variant: "outline",
                              size: "sm",
                            })}
                          >
                            Ver
                          </Link>
                        ) : null}
                      </TD>
                    </TR>
                  ))}
                </TBody>
              </Table>
            </TableWrap>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
