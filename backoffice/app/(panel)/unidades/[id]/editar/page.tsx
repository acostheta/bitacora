import Link from "next/link";
import { notFound } from "next/navigation";
import { ArrowLeft } from "lucide-react";

import { buttonClasses } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { PageHeader } from "@/components/ui/page-header";
import { UnidadForm } from "@/features/unidades/components/unidad-form";
import { getUnidad } from "@/features/unidades/queries";
import { requireAdmin } from "@/lib/auth/session";
import { TIPO_UNIDAD_LABEL, tipoUnidad } from "@/lib/types";

export default async function EditarUnidadPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { profile: actor } = await requireAdmin();
  const { id } = await params;
  const unidad = await getUnidad(id, actor);

  if (!unidad || unidad.es_staff) notFound();

  return (
    <div className="space-y-6">
      <PageHeader
        title="Editar unidad"
        description={`${unidad.nombre} · ${TIPO_UNIDAD_LABEL[tipoUnidad(unidad)]}`}
        actions={
          <Link
            href={`/unidades/${unidad.id}`}
            className={buttonClasses({ variant: "outline", size: "sm" })}
          >
            <ArrowLeft className="h-4 w-4" />
            Volver
          </Link>
        }
      />

      <Card>
        <CardHeader>
          <CardTitle>Datos de la unidad</CardTitle>
          <CardDescription>
            El tipo queda fijo; podés cambiar el nombre.
          </CardDescription>
        </CardHeader>
        <CardContent>
          <UnidadForm mode="edit" unidad={unidad} />
        </CardContent>
      </Card>
    </div>
  );
}
