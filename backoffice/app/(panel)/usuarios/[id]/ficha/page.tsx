import Link from "next/link";
import { notFound } from "next/navigation";
import {
  ArrowLeft,
  CalendarClock,
  Camera,
  Download,
  Video,
} from "lucide-react";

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
import { Field } from "@/components/ui/label";
import { PageHeader } from "@/components/ui/page-header";
import { Select } from "@/components/ui/select";
import { EvidenciaGrid } from "@/features/ficha/components/evidencia-grid";
import { LogrosSection } from "@/features/logros/components/logros-section";
import { resumenLogros } from "@/features/logros/domain";
import { getLogrosJoven } from "@/features/logros/queries";
import {
  EtapaClanCard,
  EtapaEstandarCard,
  ResumenCards,
  type EvidenciaMini,
} from "@/features/progreso/components/progreso-cards";
import type {
  ProgresoEtapaClan,
  ProgresoEtapaEstandar,
  ProgresoGrupo,
  ProgresoPruebaItem,
} from "@/features/progreso/domain";
import {
  getProgresoJoven,
  type EvidenciaDetalle,
  type ProgresoJoven,
} from "@/features/progreso/queries";
import { signedUrls } from "@/features/evidencias/queries";
import { getProfileById } from "@/features/usuarios/queries";
import { requireStaff } from "@/lib/auth/session";
import {
  TIPO_PRUEBA_LABEL,
  liderLabel,
  unidadLabel,
} from "@/lib/types";
import { formatDateTime, fullName } from "@/lib/utils";

export const metadata = { title: "Ficha del joven" };

type PruebaFoco = {
  etapa: ProgresoEtapaEstandar;
  grupo: ProgresoGrupo;
  prueba: ProgresoPruebaItem;
};

type ActividadFoco = ProgresoEtapaClan["actividadesCompletadas"][number];

export default async function FichaJovenPage({
  params,
  searchParams,
}: {
  params: Promise<{ id: string }>;
  searchParams: Promise<{
    etapa?: string;
    prueba?: string;
    actividad?: string;
    tipo?: string;
  }>;
}) {
  const { profile: actor } = await requireStaff();
  const { id } = await params;
  const query = await searchParams;

  const joven = await getProfileById(id);
  if (!joven || joven.rol !== "joven") notFound();
  if (actor.rol === "adulto" && joven.unidad_id !== actor.unidad_id) {
    notFound();
  }

  if (actor.rol === "joven" && joven.subgrupo_id !== actor.subgrupo_id) {
    notFound();
  }

  let data: ProgresoJoven | null = null;
  let logros = {
    etapas: [] as Awaited<ReturnType<typeof getLogrosJoven>>["etapas"],
    resumen: resumenLogros([]),
  };
  let error: string | null = null;

  try {
    [data, logros] = await Promise.all([
      getProgresoJoven(id),
      getLogrosJoven(id, joven.rama),
    ]);
  } catch (cause) {
    error =
      cause instanceof Error ? cause.message : "No se pudo cargar la ficha.";
  }

  if (!data && !error) notFound();

  const esComunidad = joven.rama === "comunidad";
  const logrosVisibles = query.etapa
    ? logros.etapas.filter((etapa) => etapa.etapa.id === query.etapa)
    : logros.etapas;
  const resumenLogrosVisibles = query.etapa
    ? resumenLogros(logrosVisibles)
    : logros.resumen;

  const tipo =
    query.tipo === "foto" || query.tipo === "video" ? query.tipo : "todos";

  const etapaEstandarFiltro =
    data?.tipo === "estandar"
      ? (data.etapas.find((etapa) => etapa.etapa.id === query.etapa) ?? null)
      : null;

  const etapaClanFiltro =
    data?.tipo === "clan"
      ? (data.etapas.find((etapa) => etapa.etapa.id === query.etapa) ?? null)
      : null;

  const etapaSeleccionadaId =
    etapaEstandarFiltro?.etapa.id ?? etapaClanFiltro?.etapa.id ?? "";

  const pruebaFoco = findPruebaFoco(etapaEstandarFiltro, query.prueba);
  const actividadFoco =
    etapaClanFiltro && query.actividad
      ? (etapaClanFiltro.actividadesCompletadas.find(
          (actividad) => actividad.id === query.actividad,
        ) ?? null)
      : null;

  const evidencias = data?.evidencias ?? [];
  const evidenciasVisibles =
    tipo === "todos"
      ? evidencias
      : evidencias.filter((evidencia) => evidencia.media_tipo === tipo);

  const urls = await signedUrls(
    evidenciasVisibles.map((evidencia) => evidencia.media_path),
  );

  const porPrueba = agruparMini(
    evidenciasVisibles,
    (evidencia) => evidencia.prueba_id,
  );
  const porActividadPorEtapa = agruparMiniPorEtapa(
    evidenciasVisibles,
    "clan_actividad_id",
  );
  const porPersonalPorEtapa = agruparMiniPorEtapa(
    evidenciasVisibles,
    "clan_personal_id",
  );

  const fotos = evidencias.filter(
    (evidencia) => evidencia.media_tipo === "foto",
  ).length;
  const videos = evidencias.length - fotos;
  const ultimaEvidencia = evidencias[0]?.created_at ?? null;

  const pruebasFiltro =
    etapaEstandarFiltro?.grupos.flatMap((grupo) =>
      grupo.pruebas.map((prueba) => ({
        id: prueba.id,
        nombre: prueba.nombre,
        grupo: grupo.nombre,
      })),
    ) ?? [];

  const actividadesFiltro = etapaClanFiltro?.actividadesCompletadas ?? [];

  return (
    <div className="space-y-6">
      <PageHeader
        title={`Ficha de ${joven.nombres}`}
        description={[
          unidadLabel(joven.unidad),
          joven.subgrupo?.nombre,
          joven.rol === "joven" && joven.es_lider
            ? liderLabel(joven.unidad?.tipo)
            : null,
          joven.activo ? "Activo" : "Inactivo",
        ]
          .filter(Boolean)
          .join(" · ")}
        actions={
          <div className="flex flex-wrap items-center gap-2">
            <Link
              href={`/usuarios/${joven.id}/ficha/export`}
              className={buttonClasses({ variant: "outline", size: "sm" })}
            >
              <Download className="h-4 w-4" />
              Exportar CSV
            </Link>
            <Link
              href={`/usuarios/${joven.id}`}
              className={buttonClasses({ variant: "outline", size: "sm" })}
            >
              Ver perfil
            </Link>
            <Link
              href="/usuarios"
              className={buttonClasses({ variant: "ghost", size: "sm" })}
            >
              <ArrowLeft className="h-4 w-4" />
              Volver
            </Link>
          </div>
        }
      />

      {error ? <Alert tone="error">{error}</Alert> : null}

      {data?.tipo === "sin-catalogo" && !esComunidad ? (
        <EmptyState
          title="Este joven no tiene rama"
          description="Su perfil pertenece a Staff o no tiene una unidad con catálogo asignada."
        />
      ) : null}

      {data && data.tipo !== "sin-catalogo" ? (
        <>
          <ResumenCards resumen={data.resumen} />

          <div className="flex flex-wrap items-center gap-x-5 gap-y-1 text-xs text-muted-foreground">
            <span className="flex items-center gap-1.5">
              <CalendarClock className="h-3.5 w-3.5" />
              Última evidencia: {formatDateTime(ultimaEvidencia)}
            </span>
            <span className="flex items-center gap-1.5">
              <Camera className="h-3.5 w-3.5" />
              {fotos} fotos
            </span>
            <span className="flex items-center gap-1.5">
              <Video className="h-3.5 w-3.5" />
              {videos} videos
            </span>
            <span>{fullName(joven)} · Solo lectura</span>
          </div>

          <form
            action={`/usuarios/${joven.id}/ficha`}
            className="grid gap-3 rounded-xl border border-border bg-card p-4 sm:grid-cols-2 lg:grid-cols-4"
          >
            <Field label="Etapa" htmlFor="etapa">
              <Select id="etapa" name="etapa" defaultValue={etapaSeleccionadaId}>
                <option value="">Todas las etapas</option>
                {data.etapas.map((etapa) => (
                  <option key={etapa.etapa.id} value={etapa.etapa.id}>
                    {etapa.etapa.nombre}
                  </option>
                ))}
              </Select>
            </Field>

            {data.tipo === "estandar" && etapaSeleccionadaId ? (
              <Field label="Prueba" htmlFor="prueba">
                <Select id="prueba" name="prueba" defaultValue={query.prueba ?? ""}>
                  <option value="">Todas las pruebas</option>
                  {pruebasFiltro.map((prueba) => (
                    <option key={prueba.id} value={prueba.id}>
                      {prueba.grupo} · {prueba.nombre}
                    </option>
                  ))}
                </Select>
              </Field>
            ) : null}

            {data.tipo === "clan" && etapaSeleccionadaId ? (
              <Field label="Actividad" htmlFor="actividad">
                <Select
                  id="actividad"
                  name="actividad"
                  defaultValue={query.actividad ?? ""}
                >
                  <option value="">Todas las actividades</option>
                  {actividadesFiltro.map((actividad) => (
                    <option key={actividad.id} value={actividad.id}>
                      {actividad.nombre}
                    </option>
                  ))}
                </Select>
              </Field>
            ) : null}

            <Field label="Archivos" htmlFor="tipo">
              <Select id="tipo" name="tipo" defaultValue={tipo}>
                <option value="todos">Fotos y videos</option>
                <option value="foto">Solo fotos</option>
                <option value="video">Solo videos</option>
              </Select>
            </Field>

            <div className="flex items-end gap-2">
              <button
                type="submit"
                className={buttonClasses({ size: "sm" })}
              >
                Filtrar
              </button>
              <Link
                href={`/usuarios/${joven.id}/ficha`}
                className={buttonClasses({ variant: "ghost", size: "sm" })}
              >
                Limpiar
              </Link>
            </div>
          </form>

          {pruebaFoco ? (
            <Card>
              <CardHeader>
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div className="space-y-1">
                    <CardTitle>{pruebaFoco.prueba.nombre}</CardTitle>
                    <CardDescription>
                      {pruebaFoco.etapa.etapa.nombre} · {pruebaFoco.grupo.nombre}
                    </CardDescription>
                  </div>
                  <div className="flex flex-wrap gap-1.5">
                    <Badge
                      tone={
                        pruebaFoco.prueba.tipo === "basico" ? "brand" : "neutral"
                      }
                    >
                      {TIPO_PRUEBA_LABEL[pruebaFoco.prueba.tipo]}
                    </Badge>
                    <Badge
                      tone={pruebaFoco.prueba.completada ? "success" : "warning"}
                    >
                      {pruebaFoco.prueba.completada ? "Completada" : "Pendiente"}
                    </Badge>
                    <Badge tone="info">
                      {pruebaFoco.prueba.evidencias} archivos
                    </Badge>
                  </div>
                </div>
              </CardHeader>
              <CardContent>
                <EvidenciaGrid
                  evidencias={evidenciasVisibles.filter(
                    (evidencia) =>
                      evidencia.prueba_id === pruebaFoco.prueba.id,
                  )}
                  urls={urls}
                />
              </CardContent>
            </Card>
          ) : null}

          {actividadFoco ? (
            <Card>
              <CardHeader>
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div className="space-y-1">
                    <CardTitle>{actividadFoco.nombre}</CardTitle>
                    <CardDescription>
                      {etapaClanFiltro?.etapa.nombre} · {actividadFoco.area} ·{" "}
                      {actividadFoco.subarea}
                    </CardDescription>
                  </div>
                  <Badge tone="success">Completada</Badge>
                </div>
              </CardHeader>
              <CardContent>
                <EvidenciaGrid
                  evidencias={evidenciasVisibles.filter(
                    (evidencia) =>
                      evidencia.clan_etapa_id ===
                        etapaClanFiltro?.etapa.id &&
                      evidencia.clan_actividad_id === actividadFoco.id,
                  )}
                  urls={urls}
                />
              </CardContent>
            </Card>
          ) : null}

          {!pruebaFoco && !actividadFoco && data.tipo === "estandar" ? (
            <div className="space-y-4">
              {(etapaEstandarFiltro ? [etapaEstandarFiltro] : data.etapas).map(
                (etapa) => (
                  <EtapaEstandarCard
                    key={etapa.etapa.id}
                    etapa={etapa}
                    evidenciasPorPrueba={porPrueba}
                    urls={urls}
                  />
                ),
              )}
            </div>
          ) : null}

          {!pruebaFoco && !actividadFoco && data.tipo === "clan" ? (
            <div className="space-y-4">
              {(etapaClanFiltro ? [etapaClanFiltro] : data.etapas).map(
                (etapa) => (
                  <EtapaClanCard
                    key={etapa.etapa.id}
                    etapa={etapa}
                    evidenciasPorActividad={porActividadPorEtapa.get(
                      etapa.etapa.id,
                    )}
                    evidenciasPorPersonal={porPersonalPorEtapa.get(
                      etapa.etapa.id,
                    )}
                    urls={urls}
                  />
                ),
              )}
            </div>
          ) : null}

          <p className="rounded-lg border border-border bg-card px-4 py-3 text-xs text-muted-foreground">
            El avance se calcula con las evidencias existentes. Una prueba o
            actividad con al menos una evidencia cuenta como cumplida. Los
            filtros solo cambian la vista; el resumen siempre muestra el total.
          </p>
        </>
      ) : null}

      {logrosVisibles.length > 0 ? (
        <LogrosSection
          logros={logrosVisibles}
          resumen={resumenLogrosVisibles}
        />
      ) : null}

      {esComunidad ? (
        <p className="rounded-lg border border-border bg-card px-4 py-3 text-xs text-muted-foreground">
          Comunidad avanza con indicadores de logro. No usa pruebas ni
          evidencias para el Adelanto.
        </p>
      ) : null}
    </div>
  );
}

function findPruebaFoco(
  etapa: ProgresoEtapaEstandar | null,
  pruebaId: string | undefined,
): PruebaFoco | null {
  if (!etapa || !pruebaId) return null;

  for (const grupo of etapa.grupos) {
    const prueba = grupo.pruebas.find((item) => item.id === pruebaId);
    if (prueba) return { etapa, grupo, prueba };
  }

  return null;
}

function agruparMini(
  evidencias: EvidenciaDetalle[],
  key: (evidencia: EvidenciaDetalle) => string | null,
) {
  const map = new Map<string, EvidenciaMini[]>();

  for (const evidencia of evidencias) {
    const groupKey = key(evidencia);
    if (!groupKey) continue;

    const items = map.get(groupKey) ?? [];
    items.push(mini(evidencia));
    map.set(groupKey, items);
  }

  return map;
}

function agruparMiniPorEtapa(
  evidencias: EvidenciaDetalle[],
  campo: "clan_actividad_id" | "clan_personal_id",
) {
  const map = new Map<string, Map<string, EvidenciaMini[]>>();

  for (const evidencia of evidencias) {
    const etapaId = evidencia.clan_etapa_id;
    const itemId = evidencia[campo];
    if (!etapaId || !itemId) continue;

    const itemsPorEtapa = map.get(etapaId) ?? new Map<string, EvidenciaMini[]>();
    const items = itemsPorEtapa.get(itemId) ?? [];
    items.push(mini(evidencia));
    itemsPorEtapa.set(itemId, items);
    map.set(etapaId, itemsPorEtapa);
  }

  return map;
}

function mini(evidencia: EvidenciaDetalle): EvidenciaMini {
  return {
    id: evidencia.id,
    media_tipo: evidencia.media_tipo,
    media_path: evidencia.media_path,
    descripcion: evidencia.descripcion,
  };
}
