import Link from "next/link";
import { notFound } from "next/navigation";
import { ArrowLeft, Activity } from "lucide-react";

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
import {
  DeleteEtapaForm,
} from "@/features/catalogo/components/delete-catalogo-forms";
import { EtapaForm } from "@/features/catalogo/components/etapa-form";
import { PruebaForm } from "@/features/catalogo/components/prueba-form";
import {
  getEtapaById,
  listPruebasByEtapa,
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

export default async function EtapaDetailPage({
  params,
  searchParams,
}: {
  params: Promise<{ rama: string; etapaId: string }>;
  searchParams: Promise<{ ok?: string; error?: string }>;
}) {
  const { profile } = await requireStaff();
  const { rama, etapaId } = await params;
  const messages = await searchParams;

  if (!isRamaCatalogo(rama)) notFound();
  if (profile.rol === "adulto" && profile.rama !== rama) notFound();

  const etapa = await getEtapaById(etapaId);
  if (!etapa || etapa.rama !== rama) notFound();

  const isAdmin = profile.rol === "admin";
  const isClan = rama === "clan";
  const pruebas = isClan ? [] : await listPruebasByEtapa(etapa.id);

  return (
    <div className="space-y-6">
      <PageHeader
        title={etapa.nombre}
        description={`${RAMA_LABEL[rama]} · Etapa ${etapa.orden} · ${etapa.codigo}`}
        actions={
          <Link
            href={`/catalogo/${rama}`}
            className={buttonClasses({ variant: "outline", size: "sm" })}
          >
            <ArrowLeft className="h-4 w-4" />
            Volver
          </Link>
        }
      />

      {messages.ok ? <Alert tone="success">Operación realizada.</Alert> : null}
      {messages.error ? <Alert tone="error">{messages.error}</Alert> : null}

      <div className="grid gap-4 lg:grid-cols-[1fr_380px]">
        <div className="space-y-4">
          {isClan ? (
            <Card>
              <CardHeader>
                <CardTitle>Actividades de Clan</CardTitle>
                <CardDescription>
                  Clan no usa pruebas: cada etapa define cuotas sobre el catálogo
                  compartido de 204 actividades.
                </CardDescription>
              </CardHeader>
              <CardContent className="space-y-4">
                <div className="flex flex-wrap gap-2">
                  <Badge tone="brand">
                    Básicas: {etapa.basicos_requeridos ?? 0}
                  </Badge>
                  <Badge tone="info">
                    Opcionales: {etapa.opcionales_requeridos ?? 0}
                  </Badge>
                  <Badge tone="warning">
                    Personales: {etapa.personales_requeridos ?? 0}
                  </Badge>
                </div>
                <Link
                  href="/catalogo/clan/actividades"
                  className={buttonClasses({ variant: "outline", size: "sm" })}
                >
                  <Activity className="h-4 w-4" />
                  Ver actividades
                </Link>
              </CardContent>
            </Card>
          ) : (
            <Card>
              <CardHeader className="flex-row items-start justify-between space-y-0">
                <div className="space-y-1">
                  <CardTitle>Pruebas de la etapa</CardTitle>
                  <CardDescription>
                    {pruebas.length} pruebas cargadas.
                  </CardDescription>
                </div>
                <Badge tone="neutral">{pruebas.length}</Badge>
              </CardHeader>
              <CardContent>
                {pruebas.length === 0 ? (
                  <EmptyState
                    title="Sin pruebas"
                    description={
                      isAdmin
                        ? "Creá la primera prueba con el formulario de abajo."
                        : "Esta etapa todavía no tiene pruebas cargadas."
                    }
                  />
                ) : (
                  <TableWrap>
                    <Table>
                      <THead>
                        <TR>
                          <TH>Orden</TH>
                          <TH>Grupo</TH>
                          <TH>Prueba</TH>
                          <TH>Tipo</TH>
                          <TH>Mín.</TH>
                          <TH className="text-right">Acciones</TH>
                        </TR>
                      </THead>
                      <TBody>
                        {pruebas.map((prueba) => (
                          <TR key={prueba.id}>
                            <TD className="tabular-nums text-muted-foreground">
                              {prueba.orden}
                            </TD>
                            <TD className="max-w-40 truncate text-muted-foreground">
                              {prueba.grupo}
                            </TD>
                            <TD className="font-medium">{prueba.nombre}</TD>
                            <TD>
                              <Badge
                                tone={prueba.tipo === "basico" ? "brand" : "neutral"}
                              >
                                {TIPO_PRUEBA_LABEL[prueba.tipo]}
                              </Badge>
                            </TD>
                            <TD className="tabular-nums">
                              {prueba.grupo_minimo}
                            </TD>
                            <TD className="text-right">
                              <Link
                                href={`/catalogo/${rama}/${etapa.id}/${prueba.id}`}
                                className={buttonClasses({
                                  variant: "outline",
                                  size: "sm",
                                })}
                              >
                                {isAdmin ? "Editar" : "Ver"}
                              </Link>
                            </TD>
                          </TR>
                        ))}
                      </TBody>
                    </Table>
                  </TableWrap>
                )}
              </CardContent>
            </Card>
          )}

          {isAdmin && !isClan ? (
            <Card>
              <CardHeader>
                <CardTitle>Nueva prueba</CardTitle>
                <CardDescription>
                  Las pruebas básicas y las opcionales requeridas cuentan para el
                  total del grupo.
                </CardDescription>
              </CardHeader>
              <CardContent>
                <PruebaForm
                  mode="create"
                  rama={rama}
                  etapaId={etapa.id}
                  nextOrden={nextOrden(pruebas)}
                  nextGrupoOrden={nextGrupoOrden(pruebas)}
                />
              </CardContent>
            </Card>
          ) : null}
        </div>

        <div className="space-y-4">
          <Card>
            <CardHeader>
              <CardTitle>Datos de la etapa</CardTitle>
              <CardDescription>
                {isAdmin
                  ? "Los cambios se registran en auditoría."
                  : "Solo lectura. La edición está reservada al administrador."}
              </CardDescription>
            </CardHeader>
            <CardContent>
              {isAdmin ? (
                <EtapaForm
                  mode="edit"
                  rama={rama}
                  etapa={etapa}
                  nextOrden={etapa.orden}
                />
              ) : (
                <dl className="space-y-2 text-sm">
                  <div className="flex justify-between gap-3">
                    <dt className="text-muted-foreground">Código</dt>
                    <dd className="font-mono text-xs">{etapa.codigo}</dd>
                  </div>
                  <div className="flex justify-between gap-3">
                    <dt className="text-muted-foreground">Orden</dt>
                    <dd className="tabular-nums">{etapa.orden}</dd>
                  </div>
                  <div className="flex justify-between gap-3">
                    <dt className="text-muted-foreground">Máxima insignia</dt>
                    <dd>{etapa.es_maxima_insignia ? "Sí" : "No"}</dd>
                  </div>
                  <div className="flex justify-between gap-3">
                    <dt className="text-muted-foreground">Actualizada</dt>
                    <dd>{formatDate(etapa.updated_at)}</dd>
                  </div>
                  {etapa.descripcion ? (
                    <p className="border-t border-border pt-2 text-muted-foreground">
                      {etapa.descripcion}
                    </p>
                  ) : null}
                </dl>
              )}
            </CardContent>
          </Card>

          {isAdmin ? (
            <Card>
              <CardHeader>
                <CardTitle>Zona de riesgo</CardTitle>
                <CardDescription>
                  Si la etapa tiene evidencias, el borrado se bloquea.
                </CardDescription>
              </CardHeader>
              <CardContent>
                <DeleteEtapaForm id={etapa.id} />
              </CardContent>
            </Card>
          ) : null}
        </div>
      </div>
    </div>
  );
}
