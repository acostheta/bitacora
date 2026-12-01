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
  listJovenes,
  parseEvidenciaFilters,
  type EvidenciaFilters,
} from "@/features/evidencias/queries";
import { requireStaff } from "@/lib/auth/session";
import {
  RAMAS,
  RAMA_LABEL,
  TIPO_MEDIA_LABEL,
  type Evidencia,
} from "@/lib/types";
import { formatDateTime, fullName, totalPages } from "@/lib/utils";

export const metadata = { title: "Evidencias" };

function pageHref(filters: EvidenciaFilters, page: number) {
  const params = new URLSearchParams();
  if (filters.joven) params.set("joven", filters.joven);
  if (filters.tipo !== "todos") params.set("tipo", filters.tipo);
  if (filters.rama !== "todas") params.set("rama", filters.rama);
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
    rama?: string;
    page?: string;
  }>;
}) {
  const { profile } = await requireStaff();
  const isAdmin = profile.rol === "admin";
  const params = await searchParams;
  const filters = parseEvidenciaFilters(params);

  const [jovenes, result] = await Promise.all([
    listJovenes(isAdmin ? null : profile.rama),
    listEvidencias(filters, profile),
  ]);

  return (
    <div className="space-y-6">
      <PageHeader
        title="Evidencias"
        description={
          isAdmin
            ? "Fotos y videos de todas las ramas. Solo lectura."
            : `Fotos y videos de los jóvenes de ${profile.rama ? RAMA_LABEL[profile.rama] : "tu rama"}. Solo lectura.`
        }
      />

      <form
        action="/evidencias"
        className="flex flex-col gap-3 rounded-xl border border-border bg-card p-4 sm:flex-row sm:items-center"
      >
        {isAdmin ? (
          <Select name="rama" defaultValue={filters.rama} className="sm:max-w-40">
            <option value="todas">Todas las ramas</option>
            {RAMAS.map((rama) => (
              <option key={rama} value={rama}>
                {RAMA_LABEL[rama]}
              </option>
            ))}
          </Select>
        ) : null}

        <Select name="joven" defaultValue={filters.joven} className="sm:max-w-xs">
          <option value="">Todos los jóvenes</option>
          {jovenes.map((joven) => (
            <option key={joven.id} value={joven.id}>
              {fullName(joven)}
              {isAdmin && joven.rama ? ` · ${RAMA_LABEL[joven.rama]}` : ""}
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
            filters.rama !== "todas"
              ? "Probá con otros filtros."
              : isAdmin
                ? "Cuando los jóvenes suban fotos o videos, van a aparecer acá."
                : "Cuando los jóvenes de tu rama suban fotos o videos, van a aparecer acá."
          }
        />
      ) : (
        <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
          {result.rows.map((evidencia) => (
            <EvidenciaCard
              key={evidencia.id}
              evidencia={evidencia}
              url={result.urls.get(evidencia.media_path) ?? null}
              showRama={isAdmin}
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
  showRama = false,
}: {
  evidencia: Evidencia;
  url: string | null;
  showRama?: boolean;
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
            {showRama && joven?.rama ? ` · ${RAMA_LABEL[joven.rama]}` : ""} ·{" "}
            {formatDateTime(evidencia.created_at)}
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
