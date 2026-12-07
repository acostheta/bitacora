import Link from "next/link";
import { Plus, Search } from "lucide-react";

import { Alert } from "@/components/ui/alert";
import { buttonClasses } from "@/components/ui/button";
import { EmptyState } from "@/components/ui/empty-state";
import { Input } from "@/components/ui/input";
import { PageHeader } from "@/components/ui/page-header";
import { Select } from "@/components/ui/select";
import {
  UnidadesTable,
  type UnidadRow,
} from "@/features/unidades/components/unidades-table";
import {
  listUnidades,
  parseUnidadFilters,
} from "@/features/unidades/queries";
import { requireUnitManager } from "@/lib/auth/session";
import {
  TIPO_UNIDAD_LABEL,
  TIPOS_UNIDAD,
  nombreVisibleUnidad,
  tipoUnidad,
} from "@/lib/types";

export const metadata = { title: "Unidades" };

export default async function UnidadesPage({
  searchParams,
}: {
  searchParams: Promise<{
    q?: string;
    tipo?: string;
    sort?: string;
    dir?: string;
    ok?: string;
    error?: string;
  }>;
}) {
  const { profile: actor } = await requireUnitManager();
  const params = await searchParams;
  const filters = parseUnidadFilters(params);
  const unidades = await listUnidades(actor, filters);
  const esAdmin = actor.rol === "admin";

  const rows: UnidadRow[] = unidades.map((unidad) => ({
    id: unidad.id,
    nombre: unidad.nombre,
    nombreVisible: nombreVisibleUnidad(unidad),
    tipo: tipoUnidad(unidad),
    tipoLabel: TIPO_UNIDAD_LABEL[tipoUnidad(unidad)],
    esStaff: unidad.es_staff,
    adultos: unidad.adultos,
    jovenes: unidad.jovenes,
    capacidad: unidad.capacidad,
    porcentaje: unidad.porcentaje,
    equipos: unidad.equipos,
  }));

  return (
    <div className="space-y-6">
      <PageHeader
        title={esAdmin ? "Unidades" : "Mi unidad"}
        description={
          esAdmin
            ? "Crea, filtra, ordena y administra las unidades del grupo. La membresía se calcula sobre los jóvenes registrados."
            : "Datos de membresía y usuarios de tu unidad."
        }
        actions={
          esAdmin ? (
            <Link href="/unidades/nuevo" className={buttonClasses()}>
              <Plus className="h-4 w-4" />
              Nueva unidad
            </Link>
          ) : undefined
        }
      />

      {params.ok ? <Alert tone="success">Operación realizada.</Alert> : null}
      {params.error ? <Alert tone="error">{params.error}</Alert> : null}

      <form
        action="/unidades"
        className="grid gap-3 rounded-xl border border-border bg-card p-4 sm:grid-cols-2 lg:grid-cols-6"
      >
        <div className="relative lg:col-span-2">
          <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
          <Input
            name="q"
            defaultValue={filters.q}
            placeholder="Buscar por nombre o ID"
            className="pl-9"
          />
        </div>

        {esAdmin ? (
          <Select name="tipo" defaultValue={filters.tipo}>
            <option value="todos">Todos los tipos</option>
            {TIPOS_UNIDAD.map((tipo) => (
              <option key={tipo} value={tipo}>
                {TIPO_UNIDAD_LABEL[tipo]}
              </option>
            ))}
          </Select>
        ) : null}

        <Select name="sort" defaultValue={filters.sort}>
          <option value="nombre">Nombre</option>
          <option value="tipo">Tipo</option>
          <option value="adultos">Adultos</option>
          <option value="jovenes">Jóvenes</option>
          <option value="porcentaje">Membresía</option>
        </Select>

        <Select name="dir" defaultValue={filters.dir}>
          <option value="asc">Ascendente</option>
          <option value="desc">Descendente</option>
        </Select>

        <div className="flex items-center gap-2 sm:col-span-2 lg:col-span-6">
          <button type="submit" className={buttonClasses({ size: "sm" })}>
            Filtrar
          </button>
          <Link
            href="/unidades"
            className={buttonClasses({ variant: "ghost", size: "sm" })}
          >
            Limpiar
          </Link>
          <span className="ml-auto text-xs text-muted-foreground">
            {rows.length} {rows.length === 1 ? "unidad" : "unidades"}
          </span>
        </div>
      </form>

      {rows.length === 0 ? (
        <EmptyState
          title="No hay unidades para mostrar"
          description={
            filters.q || filters.tipo !== "todos"
              ? "Prueba con otros filtros o limpia la búsqueda."
              : esAdmin
                ? "Crea la primera unidad para empezar."
                : "Todavía no tienes una unidad asignada."
          }
          action={
            esAdmin ? (
              <Link href="/unidades/nuevo" className={buttonClasses()}>
                Nueva unidad
              </Link>
            ) : undefined
          }
        />
      ) : (
        <UnidadesTable
          rows={rows}
          showAdultos={esAdmin}
          canManage={esAdmin}
        />
      )}

      {esAdmin ? (
        <p className="text-xs text-muted-foreground">
          Cada unidad mantiene su pequeño equipo “Sin asignar”. Al eliminar otro
          equipo, sus jóvenes pasan allí.
        </p>
      ) : null}
    </div>
  );
}
