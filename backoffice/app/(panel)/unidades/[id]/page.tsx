import Link from "next/link";
import { notFound } from "next/navigation";
import { ArrowLeft, Lock, Pencil, Users } from "lucide-react";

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
import { ProgressBar } from "@/features/progreso/components/progreso-cards";
import { getEtapasActuales } from "@/features/logros/etapas-actuales";
import { DeleteEquipoForm } from "@/features/unidades/components/delete-forms";
import { EquipoForm } from "@/features/unidades/components/equipo-form";
import { TeamAssignmentForm } from "@/features/usuarios/components/team-assignment-form";
import {
  contarMiembrosEquipo,
  getUnidad,
  listEquipos,
  listMiembros,
  resumenMiembros,
} from "@/features/unidades/queries";
import { requireUnitManager } from "@/lib/auth/session";
import {
  DIA_SEMANA_LABEL,
  ROL_LABEL,
  TIPO_SUBGRUPO_LABEL,
  TIPO_UNIDAD_LABEL,
  capacidadUnidad,
  liderLabel,
  nombreVisibleUnidad,
  porcentajeMembresia,
  tipoUnidad,
} from "@/lib/types";
import { calcularEdad, cn, formatDate, fullName } from "@/lib/utils";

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

  const tipo = tipoUnidad(unidad);
  const muestraEquipos = tipo === "tropa" || tipo === "comunidad";

  const [equipos, miembros] = await Promise.all([
    muestraEquipos ? listEquipos(unidad.id) : Promise.resolve([]),
    listMiembros(unidad.id),
  ]);

  const jovenes = miembros.filter((miembro) => miembro.rol === "joven");
  const etapasActuales = await getEtapasActuales(
    jovenes.map((joven) => ({ id: joven.id, rama: joven.rama })),
  );

  const esAdmin = actor.rol === "admin";
  const puedeGestionarEquipos = esAdmin || actor.unidad_id === unidad.id;
  const resumen = resumenMiembros(miembros);
  const capacidad = capacidadUnidad(tipo);
  const porcentaje = porcentajeMembresia(resumen.jovenes, tipo);
  const nombreVisible = nombreVisibleUnidad(unidad);

  return (
    <div className="space-y-6">
      <PageHeader
        title={nombreVisible}
        description={`${TIPO_UNIDAD_LABEL[tipo]} · ${
          muestraEquipos ? `${equipos.length} equipos · ` : ""
        }${miembros.length} usuarios`}
        actions={
          <div className="flex flex-wrap items-center gap-2">
            {esAdmin && !unidad.es_staff ? (
              <Link
                href={`/unidades/${unidad.id}/editar`}
                className={buttonClasses({ variant: "outline", size: "sm" })}
              >
                <Pencil className="h-4 w-4" />
                Editar
              </Link>
            ) : null}
            <Link
              href="/unidades"
              className={buttonClasses({ variant: "outline", size: "sm" })}
            >
              <ArrowLeft className="h-4 w-4" />
              Volver
            </Link>
          </div>
        }
      />

      {messages.ok ? <Alert tone="success">Operación realizada.</Alert> : null}
      {messages.error ? <Alert tone="error">{messages.error}</Alert> : null}

      {unidad.es_staff ? (
        <Alert tone="info">
          Soporte es una unidad privada para perfiles sin rama. Solo el admin la
          ve y administra.
        </Alert>
      ) : null}

      <section
        className={cn(
          "grid gap-4 sm:grid-cols-2",
          muestraEquipos ? "xl:grid-cols-4" : "xl:grid-cols-3",
        )}
      >
        <Card>
          <CardContent className="space-y-1 py-5">
            <p className="text-xs uppercase tracking-wide text-muted-foreground">
              Adultos
            </p>
            <p className="text-3xl font-semibold tabular-nums">
              {esAdmin ? resumen.adultos : "—"}
            </p>
            <p className="text-xs text-muted-foreground">
              {esAdmin ? "En la unidad" : "No visible para tu rol"}
            </p>
          </CardContent>
        </Card>
        <Card>
          <CardContent className="space-y-1 py-5">
            <p className="text-xs uppercase tracking-wide text-muted-foreground">
              Jóvenes
            </p>
            <p className="text-3xl font-semibold tabular-nums">
              {resumen.jovenes}
            </p>
            <p className="text-xs text-muted-foreground">
              {capacidad ? `Meta: ${capacidad}` : "Sin meta de membresía"}
            </p>
          </CardContent>
        </Card>
        <Card>
          <CardContent className="space-y-2 py-5">
            <p className="text-xs uppercase tracking-wide text-muted-foreground">
              Membresía
            </p>
            <p className="text-3xl font-semibold tabular-nums">
              {porcentaje === null ? "—" : `${porcentaje}%`}
            </p>
            {porcentaje === null ? (
              <p className="text-xs text-muted-foreground">No aplica</p>
            ) : (
              <ProgressBar value={porcentaje / 100} />
            )}
          </CardContent>
        </Card>
        {muestraEquipos ? (
          <Card>
            <CardContent className="space-y-1 py-5">
              <p className="text-xs uppercase tracking-wide text-muted-foreground">
                Equipos
              </p>
              <p className="text-3xl font-semibold tabular-nums">
                {equipos.length}
              </p>
              <p className="text-xs text-muted-foreground">
                Incluye “Sin asignar”
              </p>
            </CardContent>
          </Card>
        ) : null}
      </section>

      <div className="grid gap-4 lg:grid-cols-[1fr_340px]">
        <Card>
          <CardHeader>
            <CardTitle className="flex items-center gap-2">
              Información de la unidad
              {unidad.es_staff ? (
                <Lock className="h-4 w-4 text-muted-foreground" />
              ) : null}
            </CardTitle>
          </CardHeader>
          <CardContent>
            <dl className="grid gap-3 text-sm sm:grid-cols-2">
              <div>
                <dt className="text-xs uppercase tracking-wide text-muted-foreground">
                  ID
                </dt>
                <dd className="mt-1 break-all font-mono text-xs">
                  {unidad.id}
                </dd>
              </div>
              <div>
                <dt className="text-xs uppercase tracking-wide text-muted-foreground">
                  Tipo
                </dt>
                <dd className="mt-1">
                  <Badge tone={unidad.es_staff ? "warning" : "brand"}>
                    {TIPO_UNIDAD_LABEL[tipo]}
                  </Badge>
                </dd>
              </div>
              <div>
                <dt className="text-xs uppercase tracking-wide text-muted-foreground">
                  Nombre
                </dt>
                <dd className="mt-1 font-medium">{nombreVisible}</dd>
              </div>
              <div>
                <dt className="text-xs uppercase tracking-wide text-muted-foreground">
                  Creada
                </dt>
                <dd className="mt-1">{formatDate(unidad.created_at)}</dd>
              </div>
              <div>
                <dt className="text-xs uppercase tracking-wide text-muted-foreground">
                  Lugar de reunión
                </dt>
                <dd className="mt-1">{unidad.lugar_reunion ?? "—"}</dd>
              </div>
              <div>
                <dt className="text-xs uppercase tracking-wide text-muted-foreground">
                  Día y hora
                </dt>
                <dd className="mt-1">
                  {unidad.dia_reunion
                    ? DIA_SEMANA_LABEL[unidad.dia_reunion]
                    : "—"}
                  {unidad.hora_reunion
                    ? ` · ${unidad.hora_reunion.slice(0, 5)}`
                    : ""}
                </dd>
              </div>
            </dl>
          </CardContent>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>Membresía</CardTitle>
            <CardDescription>
              Jóvenes registrados sobre la meta de la unidad.
            </CardDescription>
          </CardHeader>
          <CardContent className="space-y-3 text-sm">
            <div className="flex items-center justify-between">
              <span className="text-muted-foreground">Jóvenes</span>
              <span className="font-medium tabular-nums">
                {resumen.jovenes}
                {capacidad ? ` / ${capacidad}` : ""}
              </span>
            </div>
            <div className="flex items-center justify-between">
              <span className="text-muted-foreground">Porcentaje</span>
              <span className="font-medium tabular-nums">
                {porcentaje === null ? "No aplica" : `${porcentaje}%`}
              </span>
            </div>
            {porcentaje !== null ? (
              <ProgressBar value={porcentaje / 100} />
            ) : null}
          </CardContent>
        </Card>
      </div>

      <Card>
        <CardHeader>
          <CardTitle>Usuarios de la unidad</CardTitle>
          <CardDescription>
            {esAdmin
              ? "Adultos y jóvenes asignados a esta unidad."
              : "Jóvenes de tu unidad."}
            {muestraEquipos && puedeGestionarEquipos
              ? " Cambia el equipo o patrulla desde la columna Equipo."
              : ""}
          </CardDescription>
        </CardHeader>
        <CardContent>
          {miembros.length === 0 ? (
            <EmptyState
              title="Sin usuarios"
              description="Asigna usuarios a esta unidad desde la ficha de cada usuario."
            />
          ) : (
            <TableWrap>
              <Table>
                <THead>
                  <TR>
                    <TH>Nombre</TH>
                    <TH>Edad</TH>
                    <TH>Etapa</TH>
                    <TH>Rol</TH>
                    {muestraEquipos ? <TH>Equipo</TH> : null}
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
                      <TD className="tabular-nums text-muted-foreground">
                        {calcularEdad(miembro.fecha_nacimiento) ?? "—"}
                      </TD>
                      <TD className="text-muted-foreground">
                        {miembro.rol === "joven"
                          ? (etapasActuales.get(miembro.id)?.nombre ?? "—")
                          : "—"}
                      </TD>
                      <TD>
                        <div className="flex flex-wrap gap-1">
                          <Badge
                            tone={miembro.rol === "joven" ? "neutral" : "brand"}
                          >
                            {ROL_LABEL[miembro.rol]}
                          </Badge>
                          {miembro.rol === "joven" && miembro.es_lider ? (
                            <Badge tone="info">
                              {liderLabel(unidad.tipo)}
                            </Badge>
                          ) : null}
                        </div>
                      </TD>
                      {muestraEquipos ? (
                        <TD>
                          {miembro.rol === "joven" && puedeGestionarEquipos ? (
                            <TeamAssignmentForm
                              userId={miembro.id}
                              teamId={miembro.subgrupo_id ?? ""}
                              teams={equipos.map((equipo) => ({
                                id: equipo.id,
                                nombre: equipo.nombre,
                                esSinAsignar: equipo.es_sin_asignar,
                              }))}
                            />
                          ) : (
                            <span className="text-muted-foreground">
                              {miembro.subgrupo?.nombre ?? "—"}
                            </span>
                          )}
                        </TD>
                      ) : null}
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

      {muestraEquipos ? (
        <Card>
          <CardHeader className="flex-row items-start justify-between gap-3 space-y-0">
          <div className="space-y-1">
            <CardTitle>Pequeños equipos</CardTitle>
            <CardDescription>
              El equipo “Sin asignar” recibe a los jóvenes cuando se elimina otro
              equipo.
            </CardDescription>
          </div>
          <Users className="h-4 w-4 text-muted-foreground" />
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
                      <Badge
                        tone={equipo.es_sin_asignar ? "warning" : "neutral"}
                      >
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
      ) : null}
    </div>
  );
}
