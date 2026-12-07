import Link from "next/link";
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
import { requireAdmin } from "@/lib/auth/session";

export const metadata = { title: "Nueva unidad" };

export default async function NuevaUnidadPage() {
  await requireAdmin();

  return (
    <div className="space-y-6">
      <PageHeader
        title="Nueva unidad"
        description="El tipo no se puede cambiar después. Cada unidad crea su equipo “Sin asignar”."
        actions={
          <Link
            href="/unidades"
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
            Manada, Tropa, Comunidad, Clan o Soporte.
          </CardDescription>
        </CardHeader>
        <CardContent>
          <UnidadForm mode="create" />
        </CardContent>
      </Card>
    </div>
  );
}
