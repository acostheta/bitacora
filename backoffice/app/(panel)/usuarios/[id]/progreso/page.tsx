import Link from "next/link";
import { notFound } from "next/navigation";
import { ArrowLeft } from "lucide-react";

import { Alert } from "@/components/ui/alert";
import { Badge } from "@/components/ui/badge";
import { buttonClasses } from "@/components/ui/button";
import { EmptyState } from "@/components/ui/empty-state";
import { PageHeader } from "@/components/ui/page-header";
import {
  EtapaClanCard,
  EtapaEstandarCard,
  ResumenCards,
} from "@/features/progreso/components/progreso-cards";
import { getProgresoJoven, type ProgresoJoven } from "@/features/progreso/queries";
import { getProfileById } from "@/features/usuarios/queries";
import { requireStaff } from "@/lib/auth/session";
import { RAMA_LABEL } from "@/lib/types";
import { fullName } from "@/lib/utils";

export const metadata = { title: "Progreso del joven" };

export default async function ProgresoJovenPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { profile: actor } = await requireStaff();
  const { id } = await params;

  const joven = await getProfileById(id);
  if (!joven || joven.rol !== "joven") {
    notFound();
  }

  if (actor.rol === "adulto" && joven.rama !== actor.rama) {
    notFound();
  }

  let data: ProgresoJoven | null = null;
  let error: string | null = null;

  try {
    data = await getProgresoJoven(id);
  } catch (cause) {
    error =
      cause instanceof Error
        ? cause.message
        : "No se pudo calcular el progreso.";
  }

  if (!data && !error) notFound();

  return (
    <div className="space-y-6">
      <PageHeader
        title={`Progreso de ${joven.nombres}`}
        description={[
          joven.rama ? RAMA_LABEL[joven.rama] : "Sin rama",
          joven.subgrupo?.nombre,
          joven.activo ? "Activo" : "Inactivo",
        ]
          .filter(Boolean)
          .join(" · ")}
        actions={
          <Link
            href={`/usuarios/${joven.id}`}
            className={buttonClasses({ variant: "outline", size: "sm" })}
          >
            <ArrowLeft className="h-4 w-4" />
            Volver a la ficha
          </Link>
        }
      />

      <div className="flex flex-wrap items-center gap-2">
        <Badge tone={joven.activo ? "success" : "warning"}>
          {joven.activo ? "Cuenta activa" : "Cuenta inactiva"}
        </Badge>
        <span className="text-xs text-muted-foreground">
          {fullName(joven)} · Solo lectura
        </span>
      </div>

      {error ? <Alert tone="error">{error}</Alert> : null}

      {data?.tipo === "sin-catalogo" ? (
        <EmptyState
          title="Este joven no tiene catálogo"
          description="Su perfil no tiene rama o pertenece a Comunidad, que no tiene etapas ni pruebas de Adelanto Progresivo."
        />
      ) : null}

      {data?.tipo === "estandar" ? (
        <>
          <ResumenCards resumen={data.resumen} />
          <div className="space-y-4">
            {data.etapas.map((etapa) => (
              <EtapaEstandarCard key={etapa.etapa.id} etapa={etapa} />
            ))}
          </div>
        </>
      ) : null}

      {data?.tipo === "clan" ? (
        <>
          <ResumenCards resumen={data.resumen} />
          <div className="space-y-4">
            {data.etapas.map((etapa) => (
              <EtapaClanCard key={etapa.etapa.id} etapa={etapa} />
            ))}
          </div>
        </>
      ) : null}

      {data && data.tipo !== "sin-catalogo" ? (
        <p className="rounded-lg border border-border bg-card px-4 py-3 text-xs text-muted-foreground">
          El avance se calcula con las evidencias existentes. En Bitácora no hay
          aprobación ni rechazo: una prueba o actividad con al menos una
          evidencia cuenta como cumplida.
        </p>
      ) : null}
    </div>
  );
}
