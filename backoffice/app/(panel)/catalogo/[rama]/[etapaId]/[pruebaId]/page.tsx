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
import { DeletePruebaForm } from "@/features/catalogo/components/delete-catalogo-forms";
import { PruebaForm } from "@/features/catalogo/components/prueba-form";
import {
  getEtapaById,
  getPruebaById,
  nextGrupoOrden,
  nextOrden,
} from "@/features/catalogo/queries";
import { requireStaff } from "@/lib/auth/session";
import {
  RAMA_LABEL,
  TIPO_PRUEBA_LABEL,
  isRamaCatalogo,
} from "@/lib/types";
import { formatDate } from "@/lib/utils";

export default async function PruebaDetailPage({
  params,
  searchParams,
}: {
  params: Promise<{ rama: string; etapaId: string; pruebaId: string }>;
  searchParams: Promise<{ creado?: string; error?: string }>;
}) {
  const { profile } = await requireStaff();
  const { rama, etapaId, pruebaId } = await params;
  const messages = await searchParams;

  if (!isRamaCatalogo(rama)) notFound();
  if (profile.rol === "adulto" && profile.rama !== rama) notFound();

  const etapa = await getEtapaById(etapaId);
  if (!etapa || etapa.rama !== rama) notFound();

  const prueba = await getPruebaById(pruebaId);
  if (!prueba || prueba.etapa_id !== etapa.id) notFound();

  const isAdmin = profile.rol === "admin";

  return (
    <div className="space-y-6">
      <PageHeader
        title={prueba.nombre}
        description={`${RAMA_LABEL[rama]} · ${etapa.nombre} · ${prueba.grupo}`}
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
        <Alert tone="success">Prueba creada correctamente.</Alert>
      ) : null}
      {messages.error ? <Alert tone="error">{messages.error}</Alert> : null}

      <div className="grid gap-4 lg:grid-cols-[1fr_320px]">
        <Card>
          <CardHeader>
            <CardTitle>Datos de la prueba</CardTitle>
            <CardDescription>
              {isAdmin
                ? "El orden es único dentro de la etapa."
                : "Solo lectura. La edición está reservada al administrador."}
            </CardDescription>
          </CardHeader>
          <CardContent>
            {isAdmin ? (
              <PruebaForm
                mode="edit"
                rama={rama}
                etapaId={etapa.id}
                prueba={prueba}
                nextOrden={nextOrden([prueba])}
                nextGrupoOrden={nextGrupoOrden([prueba])}
              />
            ) : (
              <div className="space-y-4 text-sm">
                <div className="flex flex-wrap gap-1.5">
                  <Badge tone={prueba.tipo === "basico" ? "brand" : "neutral"}>
                    {TIPO_PRUEBA_LABEL[prueba.tipo]}
                  </Badge>
                  <Badge tone="info">Orden {prueba.orden}</Badge>
                  <Badge tone="warning">
                    Opcionales requeridas: {prueba.grupo_minimo}
                  </Badge>
                </div>
                <p className="whitespace-pre-line text-muted-foreground">
                  {prueba.descripcion}
                </p>
                <div className="border-t border-border pt-3 text-xs text-muted-foreground">
                  <p>Grupo: {prueba.grupo}</p>
                  <p>Actualizada: {formatDate(prueba.updated_at)}</p>
                </div>
              </div>
            )}
          </CardContent>
        </Card>

        {isAdmin ? (
          <Card className="h-fit">
            <CardHeader>
              <CardTitle>Zona de riesgo</CardTitle>
              <CardDescription>
                Si la prueba tiene evidencias, el borrado se bloquea.
              </CardDescription>
            </CardHeader>
            <CardContent>
              <DeletePruebaForm id={prueba.id} nombre={prueba.nombre} />
            </CardContent>
          </Card>
        ) : null}
      </div>
    </div>
  );
}
