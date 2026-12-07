import Link from "next/link";
import { Building2, Lock, Users } from "lucide-react";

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
import { UnidadForm } from "@/features/unidades/components/unidad-form";
import {
  contarEquipos,
  contarMiembros,
  listUnidades,
  puedeCrearUnidad,
} from "@/features/unidades/queries";
import { requireUnitManager } from "@/lib/auth/session";
import { RAMA_LABEL } from "@/lib/types";

export const metadata = { title: "Unidades" };

export default async function UnidadesPage({
  searchParams,
}: {
  searchParams: Promise<{ ok?: string; error?: string }>;
}) {
  const { profile: actor } = await requireUnitManager();
  const params = await searchParams;
  const unidades = await listUnidades(actor);
  const esAdmin = puedeCrearUnidad(actor);

  return (
    <div className="space-y-6">
      <PageHeader
        title={esAdmin ? "Unidades" : "Mi unidad"}
        description={
          esAdmin
            ? "Crea las unidades del grupo y administrá sus pequeños equipos y miembros."
            : "Tu unidad, sus pequeños equipos y los jóvenes que la integran."
        }
      />

      {params.ok ? <Alert tone="success">Operación realizada.</Alert> : null}
      {params.error ? <Alert tone="error">{params.error}</Alert> : null}

      {esAdmin ? (
        <Card>
          <CardHeader>
            <CardTitle>Nueva unidad</CardTitle>
            <CardDescription>
              El tipo no se puede cambiar después. Cada unidad crea su equipo
              “Sin asignar”.
            </CardDescription>
          </CardHeader>
          <CardContent>
            <UnidadForm mode="create" />
          </CardContent>
        </Card>
      ) : null}

      {unidades.length === 0 ? (
        <EmptyState
          title="No hay unidades"
          description={
            esAdmin
              ? "Crea la primera unidad para empezar."
              : "Todavía no tienes una unidad asignada."
          }
        />
      ) : (
        <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
          {unidades.map((unidad) => (
            <Card key={unidad.id} className="flex flex-col">
              <CardHeader>
                <div className="flex items-start justify-between gap-3">
                  <div className="space-y-1">
                    <CardTitle className="flex items-center gap-2">
                      {unidad.nombre}
                      {unidad.es_staff ? (
                        <Lock className="h-4 w-4 text-muted-foreground" />
                      ) : null}
                    </CardTitle>
                    <CardDescription>
                      {unidad.es_staff
                        ? "Unidad privada de administración"
                        : unidad.tipo
                          ? RAMA_LABEL[unidad.tipo]
                          : "Sin tipo"}
                    </CardDescription>
                  </div>
                  <span className="flex h-9 w-9 items-center justify-center rounded-lg bg-secondary text-primary">
                    <Building2 className="h-4 w-4" />
                  </span>
                </div>
              </CardHeader>
              <CardContent className="flex flex-1 flex-col justify-between gap-4">
                <div className="flex flex-wrap gap-1.5">
                  <Badge tone="brand">{contarEquipos(unidad)} equipos</Badge>
                  <Badge tone="neutral">
                    <Users className="h-3 w-3" />
                    {contarMiembros(unidad)} miembros
                  </Badge>
                  {unidad.es_staff ? (
                    <Badge tone="warning">Solo admin</Badge>
                  ) : null}
                </div>
                <Link
                  href={`/unidades/${unidad.id}`}
                  className={buttonClasses({ size: "sm" })}
                >
                  {esAdmin ? "Gestionar unidad" : "Abrir mi unidad"}
                </Link>
              </CardContent>
            </Card>
          ))}
        </div>
      )}
    </div>
  );
}
