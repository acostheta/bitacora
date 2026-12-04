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
import { EtapaForm } from "@/features/catalogo/components/etapa-form";
import {
  listEtapasByRama,
  nextOrden,
} from "@/features/catalogo/queries";
import { requireStaff } from "@/lib/auth/session";
import {
  CATALOGO_POR_RAMA,
  RAMA_LABEL,
  isRamaCatalogo,
} from "@/lib/types";

export default async function CatalogoRamaPage({
  params,
  searchParams,
}: {
  params: Promise<{ rama: string }>;
  searchParams: Promise<{ ok?: string; error?: string }>;
}) {
  const { profile } = await requireStaff();
  const { rama } = await params;
  const messages = await searchParams;

  if (!isRamaCatalogo(rama)) notFound();
  if (profile.rol === "adulto" && profile.rama !== rama) notFound();

  const etapas = await listEtapasByRama(rama);
  const isAdmin = profile.rol === "admin";
  const isClan = rama === "clan";
  const isComunidad = rama === "comunidad";

  return (
    <div className="space-y-6">
      <PageHeader
        title={RAMA_LABEL[rama]}
        description={CATALOGO_POR_RAMA[rama].descripcion}
        actions={
          <div className="flex items-center gap-2">
            {isClan ? (
              <Link
                href="/catalogo/clan/actividades"
                className={buttonClasses({ variant: "outline", size: "sm" })}
              >
                <Activity className="h-4 w-4" />
                Actividades
              </Link>
            ) : null}
            <Link
              href="/catalogo"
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

      {etapas.length === 0 ? (
        <EmptyState
          title="No hay etapas cargadas"
          description={
            isAdmin
              ? "Creá la primera etapa con el formulario de abajo."
              : "Todavía no hay etapas cargadas para esta rama."
          }
        />
      ) : (
        <TableWrap>
          <Table>
            <THead>
              <TR>
                <TH>Orden</TH>
                <TH>Etapa</TH>
                <TH>Código</TH>
                <TH>
                  {isClan
                    ? "Cuotas (B/O/P)"
                    : isComunidad
                      ? "Logros"
                      : "Pruebas"}
                </TH>
                <TH>Máxima</TH>
                <TH className="text-right">Acciones</TH>
              </TR>
            </THead>
            <TBody>
              {etapas.map((etapa) => (
                <TR key={etapa.id}>
                  <TD className="tabular-nums text-muted-foreground">
                    {etapa.orden}
                  </TD>
                  <TD className="font-medium">{etapa.nombre}</TD>
                  <TD className="font-mono text-xs text-muted-foreground">
                    {etapa.codigo}
                  </TD>
                  <TD>
                    {isClan ? (
                      <span className="text-sm tabular-nums text-muted-foreground">
                        {etapa.basicos_requeridos ?? 0}/
                        {etapa.opcionales_requeridos ?? 0}/
                        {etapa.personales_requeridos ?? 0}
                      </span>
                    ) : isComunidad ? (
                      <Badge tone="success">
                        {etapa.indicadores_logro?.[0]?.count ?? 0}
                      </Badge>
                    ) : (
                      <Badge tone="neutral">
                        {etapa.pruebas?.[0]?.count ?? 0}
                      </Badge>
                    )}
                  </TD>
                  <TD>
                    {etapa.es_maxima_insignia ? (
                      <Badge tone="brand">Sí</Badge>
                    ) : (
                      <span className="text-muted-foreground">—</span>
                    )}
                  </TD>
                  <TD className="text-right">
                    <Link
                      href={`/catalogo/${rama}/${etapa.id}`}
                      className={buttonClasses({ variant: "outline", size: "sm" })}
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

      {isAdmin ? (
        <Card>
          <CardHeader>
            <CardTitle>Nueva etapa de {RAMA_LABEL[rama]}</CardTitle>
            <CardDescription>
              El código y el orden deben ser únicos dentro de la rama.
            </CardDescription>
          </CardHeader>
          <CardContent>
            <EtapaForm
              mode="create"
              rama={rama}
              nextOrden={nextOrden(etapas)}
            />
          </CardContent>
        </Card>
      ) : (
        <Alert tone="info">
          Solo el administrador puede crear o editar etapas y pruebas.
        </Alert>
      )}
    </div>
  );
}
