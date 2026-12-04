import Link from "next/link";
import { notFound } from "next/navigation";
import { ArrowLeft } from "lucide-react";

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
import { PageHeader } from "@/components/ui/page-header";
import {
  DeleteIndicadorForm,
} from "@/features/catalogo/components/delete-catalogo-forms";
import { IndicadorForm } from "@/features/catalogo/components/indicador-form";
import {
  getEtapaById,
  getIndicadorById,
} from "@/features/catalogo/queries";
import { requireStaff } from "@/lib/auth/session";
import { RAMA_LABEL, isRamaCatalogo } from "@/lib/types";
import { formatDate } from "@/lib/utils";

export default async function IndicadorDetailPage({
  params,
  searchParams,
}: {
  params: Promise<{ rama: string; etapaId: string; indicadorId: string }>;
  searchParams: Promise<{ creado?: string; error?: string }>;
}) {
  const { profile } = await requireStaff();
  const { rama, etapaId, indicadorId } = await params;
  const messages = await searchParams;

  if (!isRamaCatalogo(rama)) notFound();
  if (profile.rol === "adulto" && profile.rama !== rama) notFound();

  const etapa = await getEtapaById(etapaId);
  if (!etapa || etapa.rama !== rama) notFound();

  const indicador = await getIndicadorById(indicadorId);
  if (!indicador || indicador.etapa_id !== etapa.id) notFound();

  const isAdmin = profile.rol === "admin";

  return (
    <div className="space-y-6">
      <PageHeader
        title="Indicador de logro"
        description={`${RAMA_LABEL[rama]} · ${etapa.nombre} · ${indicador.area}`}
        actions={
          <Link
            href={`/catalogo/${rama}/${etapa.id}`}
            className={buttonClasses({ variant: "outline", size: "sm" })}
          >
            <ArrowLeft className="h-4 w-4" />
            Volver
          </Link>
        }
      />

      {messages.creado ? (
        <Alert tone="success">Indicador creado correctamente.</Alert>
      ) : null}
      {messages.error ? <Alert tone="error">{messages.error}</Alert> : null}

      <div className="grid gap-4 lg:grid-cols-[1fr_320px]">
        <Card>
          <CardHeader>
            <CardTitle>Datos del indicador</CardTitle>
            <CardDescription>
              {isAdmin
                ? "El orden es único dentro de la etapa."
                : "Solo lectura. La edición está reservada al administrador."}
            </CardDescription>
          </CardHeader>
          <CardContent>
            {isAdmin ? (
              <IndicadorForm
                mode="edit"
                rama={rama}
                etapaId={etapa.id}
                indicador={indicador}
                nextOrden={indicador.orden}
                nextAreaOrden={indicador.area_orden}
              />
            ) : (
              <div className="space-y-4 text-sm">
                <div className="flex flex-wrap gap-1.5">
                  <Badge tone="brand">{indicador.area}</Badge>
                  <Badge tone="info">Área {indicador.area_orden}</Badge>
                  <Badge tone="neutral">Orden {indicador.orden}</Badge>
                </div>
                <p className="whitespace-pre-line text-muted-foreground">
                  {indicador.descripcion}
                </p>
                <p className="border-t border-border pt-3 text-xs text-muted-foreground">
                  Actualizado: {formatDate(indicador.updated_at)}
                </p>
              </div>
            )}
          </CardContent>
        </Card>

        {isAdmin ? (
          <Card className="h-fit">
            <CardHeader>
              <CardTitle>Zona de riesgo</CardTitle>
              <CardDescription>
                Solo se puede eliminar mientras no tenga logros de jóvenes
                asociados.
              </CardDescription>
            </CardHeader>
            <CardContent>
              <DeleteIndicadorForm
                id={indicador.id}
                nombre={indicador.descripcion}
              />
            </CardContent>
          </Card>
        ) : null}
      </div>
    </div>
  );
}
