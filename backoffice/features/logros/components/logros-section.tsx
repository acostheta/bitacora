import {
  CheckCircle2,
  Circle,
  Layers,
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
import { ProgressBar } from "@/features/progreso/components/progreso-cards";
import type {
  LogroEtapaProgreso,
  ResumenLogros,
} from "@/features/logros/domain";

export function LogrosSection({
  logros,
  resumen,
}: {
  logros: LogroEtapaProgreso[];
  resumen: ResumenLogros;
}) {
  if (resumen.total === 0) return null;

  const porcentaje = Math.round(resumen.porcentaje * 100);

  const items = [
    {
      label: "Etapa actual",
      value: resumen.etapaActual?.nombre ?? "—",
      detail: resumen.etapaActual
        ? `Etapa ${resumen.etapaActual.orden}`
        : "Sin etapa",
      icon: Target,
    },
    {
      label: "Etapas completas",
      value: `${resumen.etapasCompletas}/${resumen.totalEtapas}`,
      detail: "Según indicadores",
      icon: Trophy,
    },
    {
      label: "Logros",
      value: `${resumen.logrados}/${resumen.total}`,
      detail: `${resumen.asignados} asignados`,
      icon: Layers,
    },
    {
      label: "Avance",
      value: `${porcentaje}%`,
      detail: "Sobre indicadores",
      icon: LightsIcon,
    },
  ];

  return (
    <section className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div>
          <h2 className="text-lg font-semibold tracking-tight">
            Indicadores de logro por etapa
          </h2>
          <p className="text-sm text-muted-foreground">
            Catálogo único de la unidad, asignado por el joven a cada etapa.
          </p>
        </div>
        <Badge tone="brand">{porcentaje}%</Badge>
      </div>

      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {items.map((item) => {
          const Icon = item.icon;
          return (
            <Card key={item.label}>
              <CardContent className="flex items-center justify-between gap-4 py-5">
                <div className="min-w-0 space-y-0.5">
                  <p className="text-xs font-medium uppercase tracking-wide text-muted-foreground">
                    {item.label}
                  </p>
                  <p className="truncate text-2xl font-semibold">
                    {item.value}
                  </p>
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
      </div>

      <div className="space-y-4">
        {logros.map((etapa) => (
          <Card key={etapa.etapa.id}>
            <CardHeader className="flex-row items-start justify-between gap-3 space-y-0">
              <div className="space-y-1">
                <CardTitle>{etapa.etapa.nombre}</CardTitle>
                <CardDescription>
                  Etapa {etapa.etapa.orden} · {etapa.asignados}/{etapa.meta}{" "}
                  asignados · {etapa.logrados}/{etapa.meta} cumplidos
                </CardDescription>
              </div>
              <Badge tone={etapa.completa ? "success" : "neutral"}>
                {etapa.completa
                  ? "Completa"
                  : `${Math.round(etapa.porcentaje * 100)}%`}
              </Badge>
            </CardHeader>
            <CardContent className="space-y-4">
              <ProgressBar value={etapa.porcentaje} />
              {etapa.asignados < etapa.meta ? (
                <p className="text-xs text-muted-foreground">
                  Faltan {etapa.meta - etapa.asignados} indicador(es) por asignar
                  en esta etapa.
                </p>
              ) : null}

              <div className="space-y-2">
                {etapa.areas.map((area) => (
                  <details
                    key={area.area}
                    className="rounded-lg border border-border bg-muted/20"
                  >
                    <summary className="flex cursor-pointer flex-wrap items-center justify-between gap-2 p-3 text-sm">
                      <span className="flex items-center gap-2 font-medium">
                        {area.completa ? (
                          <CheckCircle2 className="h-4 w-4 text-emerald-600" />
                        ) : (
                          <Circle className="h-4 w-4 text-muted-foreground" />
                        )}
                        {area.area}
                      </span>
                      <span className="flex items-center gap-2 text-xs text-muted-foreground">
                        <span className="tabular-nums">
                          {area.logrados}/{area.total}
                        </span>
                        <Badge tone={area.completa ? "success" : "neutral"}>
                          {area.completa
                            ? "Completa"
                            : `${Math.round(area.porcentaje * 100)}%`}
                        </Badge>
                      </span>
                    </summary>

                    <ul className="space-y-1 border-t border-border px-3 py-2">
                      {area.indicadores.map((indicador) => {
                        const logrado = indicador.logrado;
                        return (
                          <li
                            key={indicador.indicador.id}
                            className="flex items-start gap-2 py-1 text-sm"
                          >
                            {logrado ? (
                              <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-emerald-600" />
                            ) : (
                              <Circle className="mt-0.5 h-4 w-4 shrink-0 text-muted-foreground/60" />
                            )}
                            <span
                              className={
                                logrado ? "text-muted-foreground" : undefined
                              }
                            >
                              {indicador.indicador.descripcion}
                            </span>
                          </li>
                        );
                      })}
                    </ul>
                  </details>
                ))}
              </div>
            </CardContent>
          </Card>
        ))}
      </div>
    </section>
  );
}

function LightsIcon({ className }: { className?: string }) {
  return <Target className={className} />;
}
