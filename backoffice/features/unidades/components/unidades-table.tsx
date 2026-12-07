"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { Pencil } from "lucide-react";

import { Badge } from "@/components/ui/badge";
import { buttonClasses } from "@/components/ui/button";
import {
  Table,
  TableWrap,
  TBody,
  TD,
  TH,
  THead,
  TR,
} from "@/components/ui/table";
import { DeleteUnidadDialog } from "@/features/unidades/components/delete-unidad-dialog";
import { cn } from "@/lib/utils";
import type { TipoUnidad } from "@/lib/types";

export type UnidadRow = {
  id: string;
  nombre: string;
  nombreVisible: string;
  tipo: TipoUnidad;
  tipoLabel: string;
  esStaff: boolean;
  adultos: number;
  jovenes: number;
  capacidad: number | null;
  porcentaje: number | null;
  equipos: number;
};

const TIPO_BADGE: Record<TipoUnidad, string> = {
  manada: "bg-amber-100 text-amber-800",
  tropa: "bg-emerald-100 text-emerald-800",
  comunidad: "bg-sky-100 text-sky-800",
  clan: "bg-red-100 text-red-800",
  soporte: "bg-[#efe0e6] text-[#5b1736]",
};

export function UnidadesTable({
  rows,
  showAdultos,
  canManage,
}: {
  rows: UnidadRow[];
  showAdultos: boolean;
  canManage: boolean;
}) {
  const router = useRouter();

  return (
    <TableWrap>
      <Table>
        <THead>
          <TR>
            <TH>Unidad</TH>
            <TH>Tipo</TH>
            {showAdultos ? <TH>Adultos</TH> : null}
            <TH>Jóvenes</TH>
            <TH>Membresía</TH>
            <TH>Equipos</TH>
            {canManage ? <TH className="text-right">Acciones</TH> : null}
          </TR>
        </THead>
        <TBody>
          {rows.map((row) => (
            <TR
              key={row.id}
              className="cursor-pointer"
              tabIndex={0}
              onClick={() => router.push(`/unidades/${row.id}`)}
              onKeyDown={(event) => {
                if (event.key === "Enter" || event.key === " ") {
                  event.preventDefault();
                  router.push(`/unidades/${row.id}`);
                }
              }}
            >
              <TD>
                <p className="font-medium">{row.nombreVisible}</p>
                <p className="font-mono text-[11px] text-muted-foreground">
                  {row.id.slice(0, 8)}…
                </p>
              </TD>
              <TD>
                <Badge tone="neutral" className={TIPO_BADGE[row.tipo]}>
                  {row.tipoLabel}
                </Badge>
              </TD>
              {showAdultos ? (
                <TD className="tabular-nums">{row.adultos}</TD>
              ) : null}
              <TD className="tabular-nums">
                {row.jovenes}
                {row.capacidad ? (
                  <span className="text-xs text-muted-foreground">
                    {" "}
                    / {row.capacidad}
                  </span>
                ) : null}
              </TD>
              <TD>
                <Membresia
                  porcentaje={row.porcentaje}
                  jovenes={row.jovenes}
                  capacidad={row.capacidad}
                />
              </TD>
              <TD className="tabular-nums text-muted-foreground">
                {row.equipos}
              </TD>
              {canManage ? (
                <TD className="text-right">
                  <div
                    className="flex justify-end gap-2"
                    onClick={(event) => event.stopPropagation()}
                    onKeyDown={(event) => event.stopPropagation()}
                  >
                    {row.esStaff ? (
                      <Badge tone="neutral">Protegida</Badge>
                    ) : (
                      <>
                        <Link
                          href={`/unidades/${row.id}/editar`}
                          onClick={(event) => event.stopPropagation()}
                          className={buttonClasses({
                            variant: "outline",
                            size: "sm",
                          })}
                        >
                          <Pencil className="h-3.5 w-3.5" />
                          Editar
                        </Link>
                        <DeleteUnidadDialog
                          id={row.id}
                          nombre={row.nombreVisible}
                        />
                      </>
                    )}
                  </div>
                </TD>
              ) : null}
            </TR>
          ))}
        </TBody>
      </Table>
    </TableWrap>
  );
}

function Membresia({
  porcentaje,
  jovenes,
  capacidad,
}: {
  porcentaje: number | null;
  jovenes: number;
  capacidad: number | null;
}) {
  if (porcentaje === null || capacidad === null) {
    return (
      <span className="text-xs text-muted-foreground">No aplica</span>
    );
  }

  return (
    <div className="min-w-28 space-y-1">
      <div className="flex items-center justify-between gap-2 text-xs">
        <span className="font-medium tabular-nums">{porcentaje}%</span>
        <span className="text-muted-foreground tabular-nums">
          {jovenes}/{capacidad}
        </span>
      </div>
      <div className="h-1.5 w-full overflow-hidden rounded-full bg-muted">
        <div
          className={cn(
            "h-full rounded-full",
            porcentaje >= 100 ? "bg-emerald-600" : "bg-primary",
          )}
          style={{ width: `${Math.min(100, porcentaje)}%` }}
        />
      </div>
    </div>
  );
}
