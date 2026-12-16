import Link from "next/link";
import { Download, Search, UserPlus } from "lucide-react";

import { Badge } from "@/components/ui/badge";
import { buttonClasses } from "@/components/ui/button";
import { EmptyState } from "@/components/ui/empty-state";
import { Input } from "@/components/ui/input";
import { PageHeader } from "@/components/ui/page-header";
import { Select } from "@/components/ui/select";
import {
  Table,
  TableWrap,
  TBody,
  TD,
  TH,
  THead,
  TR,
} from "@/components/ui/table";
import {
  listEquiposOptions,
  listProfiles,
  listUnidadesOptions,
  parseUserFilters,
  type UserFilters,
} from "@/features/usuarios/queries";
import { getEtapasActuales } from "@/features/logros/etapas-actuales";
import { requireStaff } from "@/lib/auth/session";
import {
  ROLES,
  ROL_LABEL,
  liderLabel,
  unidadLabel,
  type Profile,
} from "@/lib/types";
import { calcularEdad, formatDate, fullName, initials } from "@/lib/utils";

export const metadata = { title: "Usuarios" };

function pageHref(filters: UserFilters, page: number) {
  const params = new URLSearchParams();
  if (filters.q) params.set("q", filters.q);
  if (filters.rol !== "todos") params.set("rol", filters.rol);
  if (filters.unidad) params.set("unidad", filters.unidad);
  if (filters.equipo) params.set("equipo", filters.equipo);
  if (filters.activo !== "todos") params.set("activo", filters.activo);
  if (page > 1) params.set("page", String(page));
  const query = params.toString();
  return query ? `/usuarios?${query}` : "/usuarios";
}

export default async function UsuariosPage({
  searchParams,
}: {
  searchParams: Promise<{
    q?: string;
    rol?: string;
    unidad?: string;
    equipo?: string;
    activo?: string;
    page?: string;
  }>;
}) {
  const { profile } = await requireStaff();
  const isAdmin = profile.rol === "admin";
  const isLeader = profile.rol === "joven" && profile.es_lider;
  const isAdult = profile.rol === "adulto";
  const params = await searchParams;
  const filters = parseUserFilters(params);

  const [unidades, equipos] = await Promise.all([
    listUnidadesOptions(profile),
    listEquiposOptions(profile),
  ]);

  let result;
  let error: string | null = null;
  try {
    result = await listProfiles(profile, filters);
  } catch (cause) {
    error =
      cause instanceof Error ? cause.message : "No se pudo cargar el listado.";
    result = {
      rows: [] as Profile[],
      total: 0,
      page: 1,
      pageSize: 20,
      totalPages: 1,
    };
  }

  const jovenes = result.rows.filter((row) => row.rol === "joven");
  const etapas = await getEtapasActuales(
    jovenes.map((row) => ({ id: row.id, rama: row.rama })),
  );

  return (
    <div className="space-y-6">
      <PageHeader
        title={isAdmin ? "Usuarios" : isLeader ? "Mi equipo" : "Jóvenes"}
        description={
          isAdmin
            ? "Altas, roles, unidades, equipos y liderazgo."
            : isLeader
              ? "Jóvenes de tu pequeño equipo. Puedes ver su ficha y evidencias."
              : "Jóvenes de tu unidad. Puedes activarlos y asignarles equipo."
        }
        actions={
          <div className="flex flex-wrap items-center gap-2">
            <Link
              href="/usuarios/export"
              className={buttonClasses({ variant: "outline" })}
            >
              <Download className="h-4 w-4" />
              Exportar CSV
            </Link>
            {isAdmin ? (
              <Link href="/usuarios/nuevo" className={buttonClasses()}>
                <UserPlus className="h-4 w-4" />
                Nuevo usuario
              </Link>
            ) : null}
          </div>
        }
      />

      <form
        action="/usuarios"
        className="grid gap-3 rounded-xl border border-border bg-card p-4 sm:grid-cols-2 lg:grid-cols-6"
      >
        <div className="relative lg:col-span-2">
          <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
          <Input
            name="q"
            defaultValue={filters.q}
            placeholder="Buscar por nombre, apellido o email"
            className="pl-9"
          />
        </div>

        {isAdmin ? (
          <Select name="rol" defaultValue={filters.rol}>
            <option value="todos">Todos los roles</option>
            {ROLES.map((rol) => (
              <option key={rol} value={rol}>
                {ROL_LABEL[rol]}
              </option>
            ))}
          </Select>
        ) : null}

        {isAdmin ? (
          <Select name="unidad" defaultValue={filters.unidad}>
            <option value="">Todas las unidades</option>
            {unidades.map((unidad) => (
              <option key={unidad.id} value={unidad.id}>
                {unidadLabel(unidad)}
              </option>
            ))}
          </Select>
        ) : null}

        {!isLeader ? (
          <Select name="equipo" defaultValue={filters.equipo}>
            <option value="">Todos los equipos</option>
            {equipos.map((equipo) => (
              <option key={equipo.id} value={equipo.id}>
                {equipo.nombre}
                {equipo.es_sin_asignar ? " (por defecto)" : ""}
              </option>
            ))}
          </Select>
        ) : null}

        <Select name="activo" defaultValue={filters.activo}>
          <option value="todos">Activos e inactivos</option>
          <option value="activos">Solo activos</option>
          <option value="inactivos">Solo inactivos</option>
        </Select>

        <div className="flex items-center gap-2 sm:col-span-2 lg:col-span-6">
          <button type="submit" className={buttonClasses({ size: "sm" })}>
            Filtrar
          </button>
          <Link
            href="/usuarios"
            className={buttonClasses({ variant: "ghost", size: "sm" })}
          >
            Limpiar
          </Link>
          <span className="ml-auto text-xs text-muted-foreground">
            {result.total} {result.total === 1 ? "registro" : "registros"}
          </span>
        </div>
      </form>

      {error ? (
        <div className="rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-800">
          {error}
        </div>
      ) : null}

      {result.rows.length === 0 && !error ? (
        <EmptyState
          title="No hay usuarios para mostrar"
          description={
            filters.q ||
            filters.rol !== "todos" ||
            filters.unidad ||
            filters.equipo
              ? "Prueba con otros filtros o limpiá la búsqueda."
              : isAdmin
                ? "Crea el primer usuario para empezar."
                : isLeader
                  ? "Todavía no hay jóvenes en tu equipo."
                  : "Todavía no hay jóvenes en tu unidad."
          }
          action={
            isAdmin ? (
              <Link href="/usuarios/nuevo" className={buttonClasses()}>
                Nuevo usuario
              </Link>
            ) : undefined
          }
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
                <TH>Unidad</TH>
                <TH>Equipo</TH>
                <TH>Estado</TH>
                {!isAdult ? <TH>Alta</TH> : null}
                <TH className="text-right">Acciones</TH>
              </TR>
            </THead>
            <TBody>
              {result.rows.map((row) => (
                <TR key={row.id}>
                  <TD>
                    <div className="flex items-center gap-3">
                      <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-secondary text-[11px] font-semibold text-secondary-foreground">
                        {initials(row)}
                      </span>
                      <div className="min-w-0">
                        <p className="truncate font-medium">{fullName(row)}</p>
                        <p className="truncate text-xs text-muted-foreground">
                          {row.email}
                        </p>
                      </div>
                    </div>
                  </TD>
                  <TD className="tabular-nums text-muted-foreground">
                    {calcularEdad(row.fecha_nacimiento) ?? "—"}
                  </TD>
                  <TD className="text-muted-foreground">
                    {row.rol === "joven"
                      ? (etapas.get(row.id)?.nombre ?? "—")
                      : "—"}
                  </TD>
                  <TD>
                    <div className="flex flex-wrap gap-1">
                      <Badge tone={row.rol === "admin" ? "brand" : "neutral"}>
                        {ROL_LABEL[row.rol]}
                      </Badge>
                      {row.rol === "joven" && row.es_lider ? (
                        <Badge tone="info">
                          {liderLabel(row.unidad?.tipo)}
                        </Badge>
                      ) : null}
                    </div>
                  </TD>
                  <TD className="text-muted-foreground">
                    {unidadLabel(row.unidad)}
                  </TD>
                  <TD className="text-muted-foreground">
                    {row.subgrupo?.nombre ?? "—"}
                  </TD>
                  <TD>
                    <Badge tone={row.activo ? "success" : "warning"}>
                      {row.activo ? "Activo" : "Inactivo"}
                    </Badge>
                  </TD>
                  {!isAdult ? (
                    <TD className="whitespace-nowrap text-muted-foreground">
                      {formatDate(row.created_at)}
                    </TD>
                  ) : null}
                  <TD className="text-right">
                    <div className="flex justify-end gap-1">
                      {row.rol === "joven" ? (
                        <>
                          <Link
                            href={`/usuarios/${row.id}/ficha`}
                            className={buttonClasses({
                              variant: "outline",
                              size: "sm",
                            })}
                          >
                            Ficha
                          </Link>
                          {!isLeader ? (
                            <Link
                              href={`/usuarios/${row.id}`}
                              className={buttonClasses({
                                variant: "ghost",
                                size: "sm",
                              })}
                            >
                              Gestionar
                            </Link>
                          ) : null}
                        </>
                      ) : isAdmin ? (
                        <Link
                          href={`/usuarios/${row.id}`}
                          className={buttonClasses({
                            variant: "outline",
                            size: "sm",
                          })}
                        >
                          Ver
                        </Link>
                      ) : null}
                    </div>
                  </TD>
                </TR>
              ))}
            </TBody>
          </Table>
        </TableWrap>
      )}

      {result.totalPages > 1 ? (
        <div className="flex items-center justify-between text-sm">
          <p className="text-muted-foreground">
            Página {result.page} de {result.totalPages}
          </p>
          <div className="flex items-center gap-2">
            {result.page > 1 ? (
              <Link
                href={pageHref(filters, result.page - 1)}
                className={buttonClasses({ variant: "outline", size: "sm" })}
              >
                Anterior
              </Link>
            ) : null}
            {result.page < result.totalPages ? (
              <Link
                href={pageHref(filters, result.page + 1)}
                className={buttonClasses({ variant: "outline", size: "sm" })}
              >
                Siguiente
              </Link>
            ) : null}
          </div>
        </div>
      ) : null}
    </div>
  );
}
