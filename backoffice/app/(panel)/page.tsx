import Link from "next/link";
import {
  BookOpen,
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
import { RAMA_LABEL } from "@/lib/types";

type CountResult = { count: number | null };

async function countQuery(
  query: PromiseLike<CountResult>,
): Promise<number> {
  const { count } = await query;
  return count ?? 0;
}

export default async function DashboardPage() {
  const { supabase, profile } = await requireStaff();
  const isAdmin = profile.rol === "admin";

  const usersQuery = supabase
    .from("profiles")
    .select("id", { count: "exact", head: true });

  if (!isAdmin) {
    usersQuery.eq("rol", "joven").eq("rama", profile.rama ?? "tropa");
  }

  const activeQuery = supabase
    .from("profiles")
    .select("id", { count: "exact", head: true })
    .eq("activo", true);

  if (!isAdmin) {
    activeQuery.eq("rol", "joven").eq("rama", profile.rama ?? "tropa");
  }

  const subgruposQuery = supabase
    .from("subgrupos")
    .select("id", { count: "exact", head: true });

  if (!isAdmin && profile.rama) {
    subgruposQuery.eq("rama", profile.rama);
  }

  const evidenciasQuery = supabase
    .from("evidencias")
    .select("id", { count: "exact", head: true });

  const [users, active, subgrupos, evidencias] = await Promise.all([
    countQuery(usersQuery),
    countQuery(activeQuery),
    countQuery(subgruposQuery),
    countQuery(evidenciasQuery),
  ]);

  const stats = isAdmin
    ? [
        { label: "Usuarios", value: users, icon: Users },
        { label: "Cuentas activas", value: active, icon: UserCheck },
        { label: "Subgrupos", value: subgrupos, icon: UsersRound },
        { label: "Evidencias", value: evidencias, icon: Images },
      ]
    : [
        { label: "Jóvenes de la rama", value: users, icon: Users },
        { label: "Jóvenes activos", value: active, icon: UserCheck },
        { label: "Subgrupos", value: subgrupos, icon: UsersRound },
        { label: "Evidencias", value: evidencias, icon: Images },
      ];

  return (
    <div className="space-y-8">
      <PageHeader
        title={`Hola, ${profile.nombres}`}
        description={
          isAdmin
            ? "Administrá usuarios, subgrupos y catálogo. Revisá las evidencias en solo lectura."
            : `Panel de la rama ${profile.rama ? RAMA_LABEL[profile.rama] : ""} para acompañar a los jóvenes y revisar sus evidencias.`
        }
        actions={
          isAdmin ? (
            <Link href="/usuarios/nuevo" className={buttonClasses()}>
              Nuevo usuario
            </Link>
          ) : (
            <Link href="/evidencias" className={buttonClasses()}>
              Ver evidencias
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
        <QuickCard
          title="Usuarios y jóvenes"
          description={
            isAdmin
              ? "Altas, roles, ramas, subgrupos y estado de las cuentas."
              : "Jóvenes de tu rama, su patrulla o equipo y su estado."
          }
          href="/usuarios"
          cta={isAdmin ? "Gestionar usuarios" : "Ver jóvenes"}
        />
        <QuickCard
          title="Catálogo"
          description={
            isAdmin
              ? "Etapas y pruebas de Manada, Tropa y Clan."
              : "Consulta de etapas y pruebas de la rama."
          }
          href="/catalogo"
          cta="Abrir catálogo"
        />
        <QuickCard
          title="Subgrupos"
          description="Patrullas de Tropa y equipos de Comunidad."
          href="/subgrupos"
          cta="Ver subgrupos"
        />
        <QuickCard
          title="Evidencias"
          description={
            isAdmin
              ? "Fotos y videos de todas las ramas, en solo lectura."
              : "Fotos y videos que subieron los jóvenes de tu rama."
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
