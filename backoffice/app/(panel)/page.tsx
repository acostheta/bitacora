import Link from "next/link";
import {
  BookOpen,
  Building2,
  Images,
  UserCheck,
  Users,
  UsersRound,
} from "lucide-react";

import { buttonClasses } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { PageHeader } from "@/components/ui/page-header";
import { requireStaff } from "@/lib/auth/session";
import { unidadLabel } from "@/lib/types";

type CountResult = { count: number | null };

async function countQuery(query: PromiseLike<CountResult>): Promise<number> {
  const { count } = await query;
  return count ?? 0;
}

export default async function DashboardPage() {
  const { supabase, profile } = await requireStaff();
  const isAdmin = profile.rol === "admin";
  const isLeader = profile.rol === "joven" && profile.es_lider;

  const usersQuery = supabase
    .from("profiles")
    .select("id", { count: "exact", head: true });

  if (!isAdmin) {
    usersQuery.eq("rol", "joven");
    if (isLeader) {
      usersQuery.eq("subgrupo_id", profile.subgrupo_id ?? "");
    } else {
      usersQuery.eq("unidad_id", profile.unidad_id);
    }
  }

  const activeQuery = supabase
    .from("profiles")
    .select("id", { count: "exact", head: true })
    .eq("activo", true);

  if (!isAdmin) {
    activeQuery.eq("rol", "joven");
    if (isLeader) {
      activeQuery.eq("subgrupo_id", profile.subgrupo_id ?? "");
    } else {
      activeQuery.eq("unidad_id", profile.unidad_id);
    }
  }

  const unidadesQuery = supabase
    .from("unidades")
    .select("id", { count: "exact", head: true });

  if (!isAdmin) {
    unidadesQuery.eq("id", profile.unidad_id);
  }

  const equiposQuery = supabase
    .from("subgrupos")
    .select("id", { count: "exact", head: true });

  if (!isAdmin) {
    if (isLeader) {
      equiposQuery.eq("id", profile.subgrupo_id ?? "");
    } else {
      equiposQuery.eq("unidad_id", profile.unidad_id);
    }
  }

  const evidenciasQuery = supabase
    .from("evidencias")
    .select("id", { count: "exact", head: true });

  const [users, active, unidades, equipos, evidencias] = await Promise.all([
    countQuery(usersQuery),
    countQuery(activeQuery),
    countQuery(unidadesQuery),
    countQuery(equiposQuery),
    countQuery(evidenciasQuery),
  ]);

  const stats = isAdmin
    ? [
        { label: "Usuarios", value: users, icon: Users },
        { label: "Cuentas activas", value: active, icon: UserCheck },
        { label: "Unidades", value: unidades, icon: Building2 },
        { label: "Evidencias", value: evidencias, icon: Images },
      ]
    : [
        {
          label: isLeader ? "Jóvenes del equipo" : "Jóvenes de la unidad",
          value: users,
          icon: Users,
        },
        { label: "Jóvenes activos", value: active, icon: UserCheck },
        { label: "Equipos", value: equipos, icon: UsersRound },
        { label: "Evidencias", value: evidencias, icon: Images },
      ];

  return (
    <div className="space-y-8">
      <PageHeader
        title={`Hola, ${profile.nombres}`}
        description={
          isAdmin
            ? "Administrá unidades, usuarios y catálogo. Revisa evidencias y fichas en solo lectura."
            : isLeader
              ? `Panel de ${profile.subgrupo?.nombre ?? "tu equipo"} para acompañar a sus jóvenes.`
              : `Panel de ${unidadLabel(profile.unidad)} para acompañar a los jóvenes y revisar sus evidencias.`
        }
        actions={
          isAdmin ? (
            <Link href="/usuarios/nuevo" className={buttonClasses()}>
              Nuevo usuario
            </Link>
          ) : (
            <Link href="/usuarios" className={buttonClasses()}>
              {isLeader ? "Ver mi equipo" : "Ver jóvenes"}
            </Link>
          )
        }
      />

      <section className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {stats.map((stat) => {
          const Icon = stat.icon;
          return (
            <Card key={stat.label}>
              <CardContent className="flex items-center justify-between gap-4 py-5">
                <div className="space-y-0.5">
                  <p className="text-xs font-medium uppercase tracking-wide text-muted-foreground">
                    {stat.label}
                  </p>
                  <p className="text-3xl font-semibold tabular-nums">
                    {stat.value}
                  </p>
                </div>
                <span className="flex h-10 w-10 items-center justify-center rounded-xl bg-secondary text-primary">
                  <Icon className="h-5 w-5" />
                </span>
              </CardContent>
            </Card>
          );
        })}
      </section>

      <section className="grid gap-4 lg:grid-cols-2">
        {isAdmin ? (
          <QuickCard
            title="Unidades"
            description="Unidades, pequeños equipos y miembros; Staff incluida."
            href="/unidades"
            cta="Gestionar unidades"
          />
        ) : (
          <QuickCard
            title={isLeader ? "Mi equipo" : "Mi unidad"}
            description={
              isLeader
                ? "Jóvenes de tu pequeño equipo, con ficha y evidencias."
                : "Jóvenes de tu unidad, equipos y fichas."
            }
            href="/usuarios"
            cta={isLeader ? "Ver mi equipo" : "Ver jóvenes"}
          />
        )}
        <QuickCard
          title={isAdmin ? "Usuarios" : "Jóvenes"}
          description={
            isAdmin
              ? "Altas, roles, unidades, equipos y liderazgo."
              : "Fichas, progreso y evidencias de tu alcance."
          }
          href="/usuarios"
          cta={isAdmin ? "Gestionar usuarios" : "Ver jóvenes"}
        />
        <QuickCard
          title="Catálogo"
          description="Etapas, pruebas y logros por unidad."
          href="/catalogo"
          cta="Abrir catálogo"
        />
        <QuickCard
          title="Evidencias"
          description={
            isAdmin
              ? "Fotos y videos de todas las unidades, en solo lectura."
              : "Fotos y videos de los jóvenes de tu alcance."
          }
          href="/evidencias"
          cta="Revisar evidencias"
        />
        {isAdmin ? (
          <QuickCard
            title="Auditoría"
            description="Registro de altas, cambios de rol y resets de contraseña."
            href="/auditoria"
            cta="Ver registro"
          />
        ) : null}
      </section>
    </div>
  );
}

function QuickCard({
  title,
  description,
  href,
  cta,
}: {
  title: string;
  description: string;
  href: string;
  cta: string;
}) {
  return (
    <Card>
      <CardHeader>
        <CardTitle>{title}</CardTitle>
        <CardDescription>{description}</CardDescription>
      </CardHeader>
      <CardContent className="pt-2">
        <Link
          href={href}
          className={buttonClasses({ variant: "outline", size: "sm" })}
        >
          {cta}
        </Link>
      </CardContent>
    </Card>
  );
}
