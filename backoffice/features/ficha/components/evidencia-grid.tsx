import Link from "next/link";
import { ImageIcon, PlayCircle } from "lucide-react";

import { EmptyState } from "@/components/ui/empty-state";
import type { EvidenciaDetalle } from "@/features/progreso/queries";
import { formatDateTime } from "@/lib/utils";

export function EvidenciaGrid({
  evidencias,
  urls,
}: {
  evidencias: EvidenciaDetalle[];
  urls: Map<string, string>;
}) {
  if (evidencias.length === 0) {
    return (
      <EmptyState
        title="Sin evidencias para este filtro"
        description="Cuando el joven suba fotos o videos, van a aparecer aquí."
      />
    );
  }

  return (
    <div className="grid gap-3 sm:grid-cols-3 lg:grid-cols-4">
      {evidencias.map((evidencia) => {
        const url = urls.get(evidencia.media_path);

        return (
          <Link
            key={evidencia.id}
            href={`/evidencias/${evidencia.id}`}
            className="group overflow-hidden rounded-lg border border-border bg-card transition-shadow hover:shadow-md"
          >
            <div className="flex aspect-square items-center justify-center overflow-hidden bg-muted">
              {evidencia.media_tipo === "foto" && url ? (
                // eslint-disable-next-line @next/next/no-img-element
                <img
                  src={url}
                  alt={evidencia.descripcion}
                  className="h-full w-full object-cover transition-transform group-hover:scale-105"
                />
              ) : evidencia.media_tipo === "video" ? (
                <div className="flex flex-col items-center gap-1 text-muted-foreground">
                  <PlayCircle className="h-8 w-8" />
                  <span className="text-xs font-medium">Video</span>
                </div>
              ) : (
                <ImageIcon className="h-8 w-8 text-muted-foreground" />
              )}
            </div>
            <div className="space-y-1 p-2.5">
              <p className="text-[11px] text-muted-foreground">
                {formatDateTime(evidencia.created_at)}
              </p>
              <p className="line-clamp-2 text-xs text-muted-foreground">
                {evidencia.descripcion}
              </p>
            </div>
          </Link>
        );
      })}
    </div>
  );
}
