import Link from "next/link";
import { notFound } from "next/navigation";
import { ArrowLeft } from "lucide-react";

import { Alert } from "@/components/ui/alert";
import { buttonClasses } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { PageHeader } from "@/components/ui/page-header";
import { DeleteSubgrupoForm } from "@/features/subgrupos/components/delete-subgrupo-form";
import { SubgrupoForm } from "@/features/subgrupos/components/subgrupo-form";
import {
  allowedSubgrupoRama,
  canManageSubgrupos,
  getSubgrupoById,
  subgrupoCount,
} from "@/features/subgrupos/queries";
import { requireStaff } from "@/lib/auth/session";
import { RAMA_LABEL, TIPO_SUBGRUPO_LABEL } from "@/lib/types";

export const metadata = { title: "Editar subgrupo" };

export default async function SubgrupoDetailPage({
  params,
  searchParams,
}: {
  params: Promise<{ id: string }>;
  searchParams: Promise<{ error?: string }>;
}) {
  const { profile } = await requireStaff();
  const { id } = await params;
  const { error } = await searchParams;

  const subgrupo = await getSubgrupoById(id);
  if (!subgrupo) notFound();

  if (profile.rol === "adulto" && subgrupo.rama !== profile.rama) {
    notFound();
  }

  const canManage = canManageSubgrupos(profile);

  return (
    <div className="space-y-6">
      <PageHeader
        title={subgrupo.nombre}
        description={`${TIPO_SUBGRUPO_LABEL[subgrupo.tipo]} de ${RAMA_LABEL[subgrupo.rama]} · ${subgrupoCount(subgrupo)} jóvenes`}
        actions={
          <Link
            href="/subgrupos"
            className={buttonClasses({ variant: "outline", size: "sm" })}
          >
            <ArrowLeft className="h-4 w-4" />
            Volver
          </Link>
        }
      />

      {error ? <Alert tone="error">{error}</Alert> : null}

      <div className="grid gap-4 lg:grid-cols-[1fr_320px]">
        <Card>
          <CardHeader>
            <CardTitle>Datos del subgrupo</CardTitle>
            <CardDescription>
              Cambiar la rama también cambia el tipo de subgrupo.
            </CardDescription>
          </CardHeader>
          <CardContent>
            {canManage ? (
              <SubgrupoForm
                mode="edit"
                subgrupo={subgrupo}
                allowedRama={allowedSubgrupoRama(profile)}
              />
            ) : (
              <Alert tone="info">
                No tenés permiso para editar subgrupos de esta rama.
              </Alert>
            )}
          </CardContent>
        </Card>

        {canManage ? (
          <Card className="h-fit">
            <CardHeader>
              <CardTitle>Zona de riesgo</CardTitle>
              <CardDescription>
                Si eliminás el subgrupo, sus jóvenes quedan sin patrulla o
                equipo. Las evidencias no se borran.
              </CardDescription>
            </CardHeader>
            <CardContent>
              <DeleteSubgrupoForm id={subgrupo.id} />
            </CardContent>
          </Card>
        ) : null}
      </div>
    </div>
  );
}
