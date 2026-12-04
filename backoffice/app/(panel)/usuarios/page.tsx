import Link from "next/link";
import { Search, UserPlus } from "lucide-react";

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
  listProfiles,
  listSubgrupoOptions,
  parseUserFilters,
  type UserFilters,
} from "@/features/usuarios/queries";
import { requireStaff } from "@/lib/auth/session";
import {
  RAMAS,
  RAMA_LABEL,
  ROLES,
  ROL_LABEL,
  type Profile,
} from "@/lib/types";
import { formatDate, fullName, initials } from "@/lib/utils";

export const metadata = { title: "Usuarios" };

function pageHref(filters: UserFilters, page: number) {
  const params = new URLSearchParams();
  if (filters.q) params.set("q", filters.q);
  if (filters.rol !== "todos") params.set("rol", filters.rol);
  if (filters.rama !== "todas") params.set("rama", filters.rama);
  if (filters.subgrupo) params.set("subgrupo", filters.subgrupo);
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
    rama?: string;
    subgrupo?: string;
    activo?: string;
    page?: string;
  }>;
}) {
  const { profile } = await requireStaff();
  const isAdmin = profile.rol === "admin";
  const params = await searchParams;
  const filters = parseUserFilters(params);

  let subgrupoOptions: Awaited<
    ReturnType<typeof listSubgrupoOptions>
  > = [];
  try {
    subgrupoOptions = await listSubgrupoOptions(profile);
  } catch {
    subgrupoOptions = [];
  }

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

  return (
    <div className="space-y-6">
      <PageHeader
        title={isAdmin ? "Usuarios" : "Jóvenes"}
        description={
          isAdmin
            ? "Altas, roles, ramas, subgrupos y estado de las cuentas."
            : `Jóvenes de la rama ${profile.rama ? RAMA_LABEL[profile.rama] : ""}. Podés activarlos y asignarles subgrupo.`
        }
        actions={
          isAdmin ? (
            <Link href="/usuarios/nuevo" className={buttonClasses()}>
              <UserPlus className="h-4 w-4" />
              Nuevo usuario
            </Link>
          ) : undefined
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
          <>
            <Select name="rol" defaultValue={filters.rol}>
              <option value="todos">Todos los roles</option>
              {ROLES.map((rol) => (
                <option key={rol} value={rol}>
                  {ROL_LABEL[rol]}
                </option>
              ))}
            </Select>

            <Select name="rama" defaultValue={filters.rama}>
              <option value="todas">Todas las ramas</option>
              {RAMAS.map((rama) => (
                <option key={rama} value={rama}>
                  {RAMA_LABEL[rama]}
                </option>
              ))}
            </Select>
          </>
        ) : null}

        <Select name="subgrupo" defaultValue={filters.subgrupo}>
          <option value="">Todos los subgrupos</option>
          {subgrupoOptions.map((subgrupo) => (
            <option key={subgrupo.id} value={subgrupo.id}>
              {subgrupo.nombre}
              {isAdmin ? ` · ${RAMA_LABEL[subgrupo.rama]}` : ""}
            </option>
          ))}
        </Select>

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
            filters.rama !== "todas" ||
            filters.subgrupo
              ? "Probá con otros filtros o limpiá la búsqueda."
              : isAdmin
                ? "Creá el primer usuario para empezar."
                : "Todavía no hay jóvenes cargados en tu rama."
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
                <TH>Rol</TH>
                <TH>Rama</TH>
                <TH>Subgrupo</TH>
                <TH>Estado</TH>
                <TH>Alta</TH>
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
                  <TD>
                    <Badge tone={row.rol === "admin" ? "brand" : "neutral"}>
                      {ROL_LABEL[row.rol]}
                    </Badge>
                  </TD>
                  <TD className="text-muted-foreground">
                    {row.rama ? RAMA_LABEL[row.rama] : "—"}
                  </TD>
                  <TD className="text-muted-foreground">
                    {row.subgrupo?.nombre ?? "—"}
                  </TD>
                  <TD>
                    <Badge tone={row.activo ? "success" : "warning"}>
                      {row.activo ? "Activo" : "Inactivo"}
                    </Badge>
                  </TD>
                  <TD className="whitespace-nowrap text-muted-foreground">
                    {formatDate(row.created_at)}
                  </TD>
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
                          <Link
                            href={`/usuarios/${row.id}`}
                            className={buttonClasses({
                              variant: "ghost",
                              size: "sm",
                            })}
                          >
                            Gestionar
                          </Link>
                        </>
                      ) : (
                        <Link
                          href={`/usuarios/${row.id}`}
                          className={buttonClasses({
                            variant: "outline",
                            size: "sm",
                          })}
                        >
                          Ver
                        </Link>
                      )}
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
            ) : (
              <span className={buttonClasses({ variant: "outline", size: "sm", className: "pointer-events-none opacity-40" })}>
                Anterior
              </span>
            )}
            {result.page < result.totalPages ? (
              <Link
                href={pageHref(filters, result.page + 1)}
                className={buttonClasses({ variant: "outline", size: "sm" })}
              >
                Siguiente
              </Link>
            ) : (
              <span className={buttonClasses({ variant: "outline", size: "sm", className: "pointer-events-none opacity-40" })}>
                Siguiente
              </span>
            )}
          </div>
        </div>
      ) : null}
    </div>
  );
}
