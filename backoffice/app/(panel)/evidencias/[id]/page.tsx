import Link from "next/link";
import { notFound } from "next/navigation";
import { ArrowLeft, PlayCircle } from "lucide-react";

import { Badge } from "@/components/ui/badge";
import { buttonClasses } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { PageHeader } from "@/components/ui/page-header";
import {
  evidenciaTitulo,
  getEvidenciaById,
  signedUrl,
} from "@/features/evidencias/queries";
import { requireStaff } from "@/lib/auth/session";
import {
  RAMA_LABEL,
  TIPO_MEDIA_LABEL,
} from "@/lib/types";
import { formatDateTime, fullName } from "@/lib/utils";

export const metadata = { title: "Detalle de evidencia" };

export default async function EvidenciaDetailPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { profile } = await requireStaff();
  const { id } = await params;

  const evidencia = await getEvidenciaById(id);
  if (!evidencia) notFound();

  if (
    profile.rol === "adulto" &&
    evidencia.joven?.unidad_id !== profile.unidad_id
  ) {
    notFound();
  }

  if (
    profile.rol === "joven" &&
    evidencia.joven?.subgrupo_id !== profile.subgrupo_id
  ) {
    notFound();
  }

  const url = await signedUrl(evidencia.media_path);

  return (
    <div className="space-y-6">
      <PageHeader
        title="Evidencia"
        description={`${evidenciaTitulo(evidencia)} · ${formatDateTime(evidencia.created_at)}`}
        actions={
          <Link
            href="/evidencias"
            className={buttonClasses({ variant: "outline", size: "sm" })}
          >
            <ArrowLeft className="h-4 w-4" />
            Volver
          </Link>
        }
      />

      <div className="grid gap-4 lg:grid-cols-[1fr_340px]">
        <Card className="overflow-hidden">
          <div className="flex min-h-72 items-center justify-center bg-black">
            {!url ? (
              <p className="p-8 text-sm text-white/70">
                No se pudo generar el enlace del archivo. Recargá la página.
              </p>
            ) : evidencia.media_tipo === "foto" ? (
              // eslint-disable-next-line @next/next/no-img-element
              <img
                src={url}
                alt={evidenciaTitulo(evidencia)}
                className="max-h-[70vh] w-full object-contain"
              />
            ) : (
              <video
                src={url}
                controls
                playsInline
                className="max-h-[70vh] w-full"
              >
                <track kind="captions" />
              </video>
            )}
          </div>
        </Card>

        <div className="space-y-4">
          <Card>
            <CardHeader>
              <CardTitle>Datos</CardTitle>
              <CardDescription>
                Solo lectura. El adulto no puede editar ni eliminar evidencias.
              </CardDescription>
            </CardHeader>
            <CardContent className="space-y-4 text-sm">
              <div className="flex flex-wrap gap-1.5">
                <Badge
                  tone={evidencia.media_tipo === "foto" ? "info" : "warning"}
                >
                  {TIPO_MEDIA_LABEL[evidencia.media_tipo]}
                </Badge>
                {evidencia.joven?.rama ? (
                  <Badge tone="brand">
                    {RAMA_LABEL[evidencia.joven.rama]}
                  </Badge>
                ) : null}
              </div>

              <dl className="space-y-2">
                <div>
                  <dt className="text-xs uppercase tracking-wide text-muted-foreground">
                    Joven
                  </dt>
                  <dd className="font-medium">
                    {evidencia.joven ? fullName(evidencia.joven) : "—"}
                  </dd>
                </div>
                <div>
                  <dt className="text-xs uppercase tracking-wide text-muted-foreground">
                    Prueba o actividad
                  </dt>
                  <dd className="font-medium">{evidenciaTitulo(evidencia)}</dd>
                </div>
                <div>
                  <dt className="text-xs uppercase tracking-wide text-muted-foreground">
                    Fecha
                  </dt>
                  <dd>{formatDateTime(evidencia.created_at)}</dd>
                </div>
              </dl>

              <div className="border-t border-border pt-3">
                <p className="text-xs uppercase tracking-wide text-muted-foreground">
                  Descripción
                </p>
                <p className="mt-1 whitespace-pre-line text-muted-foreground">
                  {evidencia.descripcion}
                </p>
              </div>
            </CardContent>
          </Card>

          {evidencia.media_tipo === "video" ? (
            <p className="flex items-center gap-2 rounded-lg bg-muted px-3 py-2 text-xs text-muted-foreground">
              <PlayCircle className="h-4 w-4" />
              El enlace del video expira en 5 minutos. Recargá la página si dejó
              de reproducirse.
            </p>
          ) : null}
        </div>
      </div>
    </div>
  );
}
