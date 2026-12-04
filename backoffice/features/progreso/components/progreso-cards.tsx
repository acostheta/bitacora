import Link from "next/link";
import {
  CheckCircle2,
  Circle,
  ImageIcon,
  Images,
  Layers,
  PlayCircle,
  Target,
  Trophy,
} from "lucide-react";

import { Badge } from "@/components/ui/badge";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import type {
  ProgresoEtapaClan,
  ProgresoEtapaEstandar,
  ProgresoGrupo,
  ResumenProgreso,
} from "@/features/progreso/domain";
import { cn } from "@/lib/utils";

export type EvidenciaMini = {
  id: string;
  media_tipo: "foto" | "video";
  media_path: string;
  descripcion: string;
};

export function ProgressBar({
  value,
  className,
}: {
  value: number;
  className?: string;
}) {
  const percentage = Math.round(Math.min(1, Math.max(0, value)) * 100);

  return (
    <div
      className={cn(
        "h-2 w-full overflow-hidden rounded-full bg-muted",
        className,
      )}
      role="progressbar"
      aria-valuenow={percentage}
      aria-valuemin={0}
      aria-valuemax={100}
    >
      <div
        className="h-full rounded-full bg-primary transition-[width]"
        style={{ width: `${percentage}%` }}
      />
    </div>
  );
}

export function ResumenCards({ resumen }: { resumen: ResumenProgreso }) {
  const porcentaje = Math.round(resumen.porcentaje * 100);

  const items = [
    {
      label: "Etapa actual",
      value: resumen.etapaActual?.nombre ?? "—",
      detail: resumen.etapaActual
        ? `Etapa ${resumen.etapaActual.orden}`
        : "Sin catálogo",
      icon: Target,
    },
    {
      label: "Etapas completas",
      value: `${resumen.etapasCompletas}/${resumen.totalEtapas}`,
      detail: "Según evidencias",
      icon: Trophy,
    },
    {
      label: "Avance",
      value: `${porcentaje}%`,
      detail: `${resumen.completadosRequeridos}/${resumen.totalRequeridos} requeridas`,
      icon: Layers,
    },
    {
      label: "Evidencias",
      value: String(resumen.evidencias),
      detail: "Archivos subidos",
      icon: Images,
    },
  ];

  return (
    <section className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
      {items.map((item) => {
        const Icon = item.icon;
        return (
          <Card key={item.label}>
            <CardContent className="flex items-center justify-between gap-4 py-5">
              <div className="min-w-0 space-y-0.5">
                <p className="text-xs font-medium uppercase tracking-wide text-muted-foreground">
                  {item.label}
                </p>
                <p className="truncate text-2xl font-semibold">{item.value}</p>
                <p className="truncate text-xs text-muted-foreground">
                  {item.detail}
                </p>
              </div>
              <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-secondary text-primary">
                <Icon className="h-5 w-5" />
              </span>
            </CardContent>
          </Card>
        );
      })}
    </section>
  );
}

export function EtapaEstandarCard({
  etapa,
  evidenciasPorPrueba,
  urls,
}: {
  etapa: ProgresoEtapaEstandar;
  evidenciasPorPrueba?: Map<string, EvidenciaMini[]>;
  urls?: Map<string, string>;
}) {
  const porcentaje = Math.round(etapa.porcentaje * 100);

  return (
    <Card>
      <CardHeader className="flex-row items-start justify-between gap-3 space-y-0">
        <div className="space-y-1">
          <CardTitle>{etapa.etapa.nombre}</CardTitle>
          <CardDescription>
            Etapa {etapa.etapa.orden} · {etapa.grupos.length} grupos ·{" "}
            {etapa.gruposCompletos} completos
          </CardDescription>
        </div>
        <Badge tone={etapa.completa ? "success" : "neutral"}>
          {etapa.completa ? "Completa" : `${porcentaje}%`}
        </Badge>
      </CardHeader>
      <CardContent className="space-y-4">
        <ProgressBar value={etapa.porcentaje} />

        <div className="flex flex-wrap gap-x-4 gap-y-1 text-xs text-muted-foreground">
          <span>
            Requeridas{" "}
            <strong className="text-foreground">
              {etapa.completadosRequeridos}/{etapa.totalRequeridos}
            </strong>
          </span>
          <span>
            Básicas{" "}
            <strong className="text-foreground">
              {etapa.basicosCompletados}/{etapa.totalBasicos}
            </strong>
          </span>
          <span>
            Opcionales{" "}
            <strong className="text-foreground">
              {etapa.opcionalesCompletados}/{etapa.totalOpcionales}
            </strong>
          </span>
        </div>

        <div className="space-y-2">
          {etapa.grupos.map((grupo) => (
            <GrupoProgreso
              key={`${grupo.nombre}-${grupo.grupoOrden}`}
              grupo={grupo}
              evidenciasPorPrueba={evidenciasPorPrueba}
              urls={urls}
            />
          ))}
        </div>
      </CardContent>
    </Card>
  );
}

function GrupoProgreso({
  grupo,
  evidenciasPorPrueba,
  urls,
}: {
  grupo: ProgresoGrupo;
  evidenciasPorPrueba?: Map<string, EvidenciaMini[]>;
  urls?: Map<string, string>;
}) {
  return (
    <details
      open={!grupo.completo}
      className="rounded-lg border border-border bg-muted/20"
    >
      <summary className="flex cursor-pointer flex-wrap items-center justify-between gap-2 p-3 text-sm">
        <span className="flex items-center gap-2 font-medium">
          {grupo.completo ? (
            <CheckCircle2 className="h-4 w-4 text-emerald-600" />
          ) : (
            <Circle className="h-4 w-4 text-muted-foreground" />
          )}
          {grupo.nombre}
        </span>
        <span className="flex items-center gap-2 text-xs text-muted-foreground">
          <span className="tabular-nums">
            {grupo.completadosRequeridos}/{grupo.totalRequeridos}
          </span>
          {grupo.esElectivo ? (
            <Badge tone="info">{grupo.minimo} opcionales</Badge>
          ) : (
            <Badge tone="neutral">Solo básicas</Badge>
          )}
        </span>
      </summary>

      <ul className="space-y-1 border-t border-border px-3 py-2">
        {grupo.pruebas.map((prueba) => (
          <li key={prueba.id} className="flex items-start gap-2 py-1 text-sm">
            {prueba.completada ? (
              <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-emerald-600" />
            ) : (
              <Circle className="mt-0.5 h-4 w-4 shrink-0 text-muted-foreground/60" />
            )}
            <div className="flex-1 space-y-1">
              <span
                className={cn(
                  "block",
                  prueba.completada && "text-muted-foreground",
                )}
              >
                {prueba.nombre}
              </span>
              <EvidenciaThumbs
                evidencias={evidenciasPorPrueba?.get(prueba.id)}
                urls={urls}
              />
            </div>
            {prueba.evidencias > 0 ? (
              <Badge tone="success">{prueba.evidencias}</Badge>
            ) : null}
            <span className="text-[11px] uppercase tracking-wide text-muted-foreground">
              {prueba.tipo === "basico" ? "Básica" : "Opcional"}
            </span>
          </li>
        ))}
      </ul>
    </details>
  );
}

export function EtapaClanCard({
  etapa,
  evidenciasPorActividad,
  evidenciasPorPersonal,
  urls,
}: {
  etapa: ProgresoEtapaClan;
  evidenciasPorActividad?: Map<string, EvidenciaMini[]>;
  evidenciasPorPersonal?: Map<string, EvidenciaMini[]>;
  urls?: Map<string, string>;
}) {
  const porcentaje = Math.round(etapa.porcentaje * 100);

  return (
    <Card>
      <CardHeader className="flex-row items-start justify-between gap-3 space-y-0">
        <div className="space-y-1">
          <CardTitle>{etapa.etapa.nombre}</CardTitle>
          <CardDescription>
            Etapa {etapa.etapa.orden} · cuotas B/O/P ·{" "}
            {etapa.completadosRequeridos}/{etapa.totalRequeridos} requeridas
          </CardDescription>
        </div>
        <Badge tone={etapa.completa ? "success" : "neutral"}>
          {etapa.completa ? "Completa" : `${porcentaje}%`}
        </Badge>
      </CardHeader>
      <CardContent className="space-y-4">
        <ProgressBar value={etapa.porcentaje} />

        <div className="grid gap-3 sm:grid-cols-3">
          <Cuota
            label="Básicas"
            completadas={etapa.basicosCompletados}
            requeridas={etapa.basicosRequeridos}
          />
          <Cuota
            label="Opcionales"
            completadas={etapa.opcionalesCompletados}
            requeridas={etapa.opcionalesRequeridos}
          />
          {etapa.personalesRequeridos > 0 ||
          etapa.personalesCompletadas.length > 0 ? (
            <Cuota
              label="Personales"
              completadas={etapa.personalesCompletadas.length}
              requeridas={etapa.personalesRequeridos}
            />
          ) : null}
        </div>

        <details className="rounded-lg border border-border bg-muted/20">
          <summary className="cursor-pointer p-3 text-sm font-medium">
            Actividades completadas ({etapa.actividadesCompletadas.length})
          </summary>
          {etapa.actividadesCompletadas.length === 0 ? (
            <p className="border-t border-border px-3 py-3 text-sm text-muted-foreground">
              Todavía no hay actividades de Clan completadas en esta etapa.
            </p>
          ) : (
            <ul className="space-y-1 border-t border-border px-3 py-2">
              {etapa.actividadesCompletadas.map((actividad) => (
                <li
                  key={actividad.id}
                  className="flex items-start gap-2 py-1 text-sm"
                >
                  <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-emerald-600" />
                  <div className="flex-1">
                    <span>{actividad.nombre}</span>
                    <span className="block text-xs text-muted-foreground">
                      {actividad.area} · {actividad.subarea}
                    </span>
                    <EvidenciaThumbs
                      evidencias={evidenciasPorActividad?.get(actividad.id)}
                      urls={urls}
                    />
                  </div>
                  <Badge
                    tone={actividad.tipo === "basico" ? "brand" : "neutral"}
                  >
                    {actividad.tipo === "basico" ? "Básica" : "Opcional"}
                  </Badge>
                </li>
              ))}
            </ul>
          )}
        </details>

        {etapa.personalesRequeridos > 0 ||
        etapa.personalesCompletadas.length > 0 ? (
          <details className="rounded-lg border border-border bg-muted/20">
            <summary className="cursor-pointer p-3 text-sm font-medium">
              Actividades personales (
              {etapa.personalesCompletadas.length})
            </summary>
            {etapa.personalesCompletadas.length === 0 ? (
              <p className="border-t border-border px-3 py-3 text-sm text-muted-foreground">
                Sin actividades personales con evidencia.
              </p>
            ) : (
              <ul className="space-y-1 border-t border-border px-3 py-2">
                {etapa.personalesCompletadas.map((personal) => (
                  <li
                    key={personal.id}
                    className="flex items-start gap-2 py-1 text-sm"
                  >
                    <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-emerald-600" />
                    <div className="flex-1">
                      <span>{personal.nombre}</span>
                      <EvidenciaThumbs
                        evidencias={evidenciasPorPersonal?.get(personal.id)}
                        urls={urls}
                      />
                    </div>
                  </li>
                ))}
              </ul>
            )}
          </details>
        ) : null}
      </CardContent>
    </Card>
  );
}

function EvidenciaThumbs({
  evidencias,
  urls,
}: {
  evidencias?: EvidenciaMini[];
  urls?: Map<string, string>;
}) {
  if (!evidencias || evidencias.length === 0) return null;

  return (
    <div className="flex flex-wrap items-center gap-1.5 pt-1">
      {evidencias.slice(0, 4).map((evidencia) => {
        const url = urls?.get(evidencia.media_path);

        return (
          <Link
            key={evidencia.id}
            href={`/evidencias/${evidencia.id}`}
            title={evidencia.descripcion}
            className="flex h-10 w-10 items-center justify-center overflow-hidden rounded-md border border-border bg-muted"
          >
            {evidencia.media_tipo === "foto" && url ? (
              // eslint-disable-next-line @next/next/no-img-element
              <img
                src={url}
                alt={evidencia.descripcion}
                className="h-full w-full object-cover"
              />
            ) : evidencia.media_tipo === "video" ? (
              <PlayCircle className="h-4 w-4 text-muted-foreground" />
            ) : (
              <ImageIcon className="h-4 w-4 text-muted-foreground" />
            )}
          </Link>
        );
      })}
      {evidencias.length > 4 ? (
        <span className="text-[11px] text-muted-foreground">
          +{evidencias.length - 4}
        </span>
      ) : null}
    </div>
  );
}

function Cuota({
  label,
  completadas,
  requeridas,
}: {
  label: string;
  completadas: number;
  requeridas: number;
}) {
  const validas = Math.min(completadas, requeridas);

  return (
    <div className="rounded-lg border border-border p-3">
      <div className="flex items-center justify-between gap-2 text-sm">
        <span className="text-muted-foreground">{label}</span>
        <span className="font-medium tabular-nums">
          {validas}/{requeridas}
        </span>
      </div>
      <ProgressBar
        value={requeridas > 0 ? validas / requeridas : 0}
        className="mt-2 h-1.5"
      />
      {completadas > requeridas ? (
        <p className="mt-1 text-[11px] text-muted-foreground">
          {completadas} completadas en total
        </p>
      ) : null}
    </div>
  );
}
