import Link from "next/link";
import { ImageIcon, PlayCircle } from "lucide-react";

import { Badge } from "@/components/ui/badge";
import { buttonClasses } from "@/components/ui/button";
import { EmptyState } from "@/components/ui/empty-state";
import { PageHeader } from "@/components/ui/page-header";
import { Select } from "@/components/ui/select";
import {
  evidenciaTitulo,
  listEvidencias,
  listJovenesAlcance,
  parseEvidenciaFilters,
  type EvidenciaFilters,
} from "@/features/evidencias/queries";
import {
  listEquiposOptions,
  listUnidadesOptions,
} from "@/features/usuarios/queries";
import { requireStaff } from "@/lib/auth/session";
import {
  RAMA_LABEL,
  TIPO_MEDIA_LABEL,
  nombreVisibleUnidad,
  type Evidencia,
} from "@/lib/types";
import { formatDateTime, fullName, totalPages } from "@/lib/utils";

export const metadata = { title: "Evidencias" };

function pageHref(filters: EvidenciaFilters, page: number) {
  const params = new URLSearchParams();
  if (filters.joven) params.set("joven", filters.joven);
  if (filters.tipo !== "todos") params.set("tipo", filters.tipo);
  if (filters.unidad) params.set("unidad", filters.unidad);
  if (filters.equipo) params.set("equipo", filters.equipo);
  if (page > 1) params.set("page", String(page));
  const query = params.toString();
  return query ? `/evidencias?${query}` : "/evidencias";
}

export default async function EvidenciasPage({
  searchParams,
}: {
  searchParams: Promise<{
    joven?: string;
    tipo?: string;
    unidad?: string;
    equipo?: string;
    page?: string;
  }>;
}) {
  const { profile } = await requireStaff();
  const isAdmin = profile.rol === "admin";
  const isLeader = profile.rol === "joven" && profile.es_lider;
  const params = await searchParams;
  const filters = parseEvidenciaFilters(params);

  const [jovenes, result, unidades, equipos] = await Promise.all([
    listJovenesAlcance(profile),
    listEvidencias(filters, profile),
    isLeader ? Promise.resolve([]) : listUnidadesOptions(profile),
    isLeader ? Promise.resolve([]) : listEquiposOptions(profile),
  ]);

  return (
    <div className="space-y-6">
      <PageHeader
        title="Evidencias"
        description={
          isAdmin
            ? "Fotos y videos de todas las unidades. Solo lectura."
            : isLeader
              ? "Fotos y videos de los jóvenes de tu pequeño equipo. Solo lectura."
              : "Fotos y videos de los jóvenes de tu unidad. Solo lectura."
        }
      />

      <form
        action="/evidencias"
        className="flex flex-col gap-3 rounded-xl border border-border bg-card p-4 sm:flex-row sm:items-center"
      >
        {isAdmin ? (
          <Select name="unidad" defaultValue={filters.unidad} className="sm:max-w-48">
            <option value="">Todas las unidades</option>
            {unidades.map((unidad) => (
              <option key={unidad.id} value={unidad.id}>
                {nombreVisibleUnidad(unidad)}
              </option>
            ))}
          </Select>
        ) : null}

        {!isLeader ? (
          <Select name="equipo" defaultValue={filters.equipo} className="sm:max-w-48">
            <option value="">Todos los equipos</option>
            {equipos.map((equipo) => (
              <option key={equipo.id} value={equipo.id}>
                {equipo.nombre}
                {equipo.es_sin_asignar ? " (por defecto)" : ""}
              </option>
            ))}
          </Select>
        ) : null}

        <Select name="joven" defaultValue={filters.joven} className="sm:max-w-xs">
          <option value="">Todos los jóvenes</option>
          {jovenes.map((joven) => (
            <option key={joven.id} value={joven.id}>
              {fullName(joven)}
              {joven.equipo?.nombre ? ` · ${joven.equipo.nombre}` : ""}
              {isAdmin && joven.unidad
                ? ` · ${nombreVisibleUnidad({
                    nombre: joven.unidad.nombre,
                    tipo: joven.rama,
                    es_staff: joven.unidad.es_staff,
                  })}`
                : ""}
            </option>
          ))}
        </Select>

        <Select name="tipo" defaultValue={filters.tipo} className="sm:max-w-40">
          <option value="todos">Fotos y videos</option>
          <option value="foto">Solo fotos</option>
          <option value="video">Solo videos</option>
        </Select>

        <button type="submit" className={buttonClasses({ size: "sm" })}>
          Filtrar
        </button>
        <Link
          href="/evidencias"
          className={buttonClasses({ variant: "ghost", size: "sm" })}
        >
          Limpiar
        </Link>

        <span className="text-xs text-muted-foreground sm:ml-auto">
          {result.total} {result.total === 1 ? "evidencia" : "evidencias"}
        </span>
      </form>

      {result.rows.length === 0 ? (
        <EmptyState
          title="No hay evidencias para mostrar"
          description={
            filters.joven ||
            filters.tipo !== "todos" ||
            filters.unidad ||
            filters.equipo
              ? "Prueba con otros filtros."
              : isAdmin
                ? "Cuando los jóvenes suban fotos o videos, van a aparecer aquí."
                : isLeader
                  ? "Cuando tu equipo suba fotos o videos, van a aparecer aquí."
                  : "Cuando los jóvenes de tu unidad suban fotos o videos, van a aparecer aquí."
          }
        />
      ) : (
        <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
          {result.rows.map((evidencia) => (
            <EvidenciaCard
              key={evidencia.id}
              evidencia={evidencia}
              url={result.urls.get(evidencia.media_path) ?? null}
              showContext={isAdmin}
            />
          ))}
        </div>
      )}

      {result.totalPages > 1 ? (
        <div className="flex items-center justify-between text-sm">
          <p className="text-muted-foreground">
            Página {result.page} de {totalPages(result.total, result.pageSize)}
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

function EvidenciaCard({
  evidencia,
  url,
  showContext = false,
}: {
  evidencia: Evidencia;
  url: string | null;
  showContext?: boolean;
}) {
  const joven = evidencia.joven;

  return (
    <article className="flex flex-col overflow-hidden rounded-xl border border-border bg-card shadow-sm">
      <Link
        href={`/evidencias/${evidencia.id}`}
        className="relative flex h-44 items-center justify-center overflow-hidden bg-muted"
      >
        {evidencia.media_tipo === "foto" && url ? (
          // eslint-disable-next-line @next/next/no-img-element
          <img
            src={url}
            alt={evidenciaTitulo(evidencia)}
            className="h-full w-full object-cover transition-transform hover:scale-105"
          />
        ) : (
          <div className="flex flex-col items-center gap-2 text-muted-foreground">
            {evidencia.media_tipo === "video" ? (
              <PlayCircle className="h-9 w-9" />
            ) : (
              <ImageIcon className="h-9 w-9" />
            )}
            <span className="text-xs font-medium">
              {evidencia.media_tipo === "video"
                ? "Video"
                : "Vista previa no disponible"}
            </span>
          </div>
        )}
        <Badge
          tone={evidencia.media_tipo === "foto" ? "info" : "warning"}
          className="absolute left-3 top-3"
        >
          {TIPO_MEDIA_LABEL[evidencia.media_tipo]}
        </Badge>
      </Link>

      <div className="flex flex-1 flex-col gap-2 p-4">
        <div>
          <p className="line-clamp-2 text-sm font-semibold">
            {evidenciaTitulo(evidencia)}
          </p>
          <p className="text-xs text-muted-foreground">
            {joven ? fullName(joven) : "Joven"}
            {showContext && joven?.unidad
              ? ` · ${nombreVisibleUnidad({
                  nombre: joven.unidad.nombre,
                  tipo: joven.rama,
                  es_staff: joven.unidad.es_staff,
                })}`
              : ""}
            {showContext && joven?.equipo?.nombre
              ? ` · ${joven.equipo.nombre}`
              : ""}{" "}
            · {formatDateTime(evidencia.created_at)}
          </p>
        </div>
        <p className="line-clamp-2 text-xs text-muted-foreground">
          {evidencia.descripcion}
        </p>
        <div className="mt-auto pt-2">
          <Link
            href={`/evidencias/${evidencia.id}`}
            className={buttonClasses({ variant: "outline", size: "sm" })}
          >
            Ver evidencia
          </Link>
        </div>
      </div>
    </article>
  );
}
