import Link from "next/link";
import { BookOpen, Layers } from "lucide-react";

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
import { getCatalogSummary } from "@/features/catalogo/queries";
import { requireStaff } from "@/lib/auth/session";
import { CATALOGO_POR_RAMA, RAMA_LABEL } from "@/lib/types";

export const metadata = { title: "Catálogo" };

export default async function CatalogoPage() {
  const { profile } = await requireStaff();
  const summary = await getCatalogSummary();

  const visible =
    profile.rol === "admin"
      ? summary
      : summary.filter((item) => item.rama === profile.rama);

  return (
    <div className="space-y-6">
      <PageHeader
        title="Catálogo"
        description={
          profile.rol === "admin"
            ? "Etapas, pruebas y actividades del Adelanto Progresivo. Los cambios impactan a todos los jóvenes."
            : "Consulta de etapas y pruebas de tu rama. La edición está reservada al administrador."
        }
      />

      {visible.length === 0 ? (
        <EmptyState
          title="No hay catálogo disponible"
          description="Tu unidad no tiene una rama con catálogo cargado."
        />
      ) : (
        <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-4">
          {visible.map((item) => (
            <Card key={item.rama} className="flex flex-col">
              <CardHeader>
                <div className="flex items-start justify-between gap-3">
                  <div className="space-y-1">
                    <CardTitle>{RAMA_LABEL[item.rama]}</CardTitle>
                    <CardDescription>
                      {CATALOGO_POR_RAMA[item.rama].descripcion}
                    </CardDescription>
                  </div>
                  <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-secondary text-primary">
                    <BookOpen className="h-4 w-4" />
                  </span>
                </div>
              </CardHeader>
              <CardContent className="flex flex-1 flex-col justify-between gap-4">
                <div className="flex flex-wrap gap-1.5">
                  <Badge tone="brand">
                    {item.etapas} {item.etapas === 1 ? "etapa" : "etapas"}
                  </Badge>
                  {item.rama === "clan" ? (
                    <Badge tone="info">
                      {item.actividades} actividades
                    </Badge>
                  ) : null}
                  {item.pruebas > 0 ? (
                    <Badge tone="neutral">{item.pruebas} pruebas</Badge>
                  ) : null}
                  {item.indicadores > 0 ? (
                    <Badge tone="success">
                      {item.indicadores} logros
                    </Badge>
                  ) : null}
                </div>
                <div className="flex items-center gap-2">
                  <Link
                    href={`/catalogo/${item.rama}`}
                    className={buttonClasses({ size: "sm" })}
                  >
                    Ver etapas
                  </Link>
                  {item.rama === "clan" ? (
                    <Link
                      href="/catalogo/clan/actividades"
                      className={buttonClasses({ variant: "outline", size: "sm" })}
                    >
                      Actividades
                    </Link>
                  ) : null}
                </div>
              </CardContent>
            </Card>
          ))}
        </div>
      )}

      <Card>
        <CardContent className="flex items-start gap-3 py-4 text-sm text-muted-foreground">
          <Layers className="mt-0.5 h-4 w-4 shrink-0" />
          <p>
            El catálogo es compartido: una edición afecta a todos los jóvenes de
            la rama. Las etapas y pruebas con evidencias no se pueden eliminar;
            primero hay que depurar los registros.
          </p>
        </CardContent>
      </Card>
    </div>
  );
}
