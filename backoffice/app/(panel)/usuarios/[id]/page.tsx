import Link from "next/link";
import { notFound, redirect } from "next/navigation";
import { ArrowLeft, Mail, ShieldCheck } from "lucide-react";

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
import { PageHeader } from "@/components/ui/page-header";
import { AdultUserForm } from "@/features/usuarios/components/adult-user-form";
import { AdminUserForm } from "@/features/usuarios/components/admin-user-form";
import { ResetPasswordForm } from "@/features/usuarios/components/reset-password-form";
import {
  getProfileById,
  listEquiposOptions,
  listUnidadesOptions,
} from "@/features/usuarios/queries";
import { requireStaff } from "@/lib/auth/session";
import {
  ROL_LABEL,
  liderLabel,
  unidadLabel,
} from "@/lib/types";
import { formatDate, fullName, initials } from "@/lib/utils";

export const metadata = { title: "Detalle de usuario" };

export default async function UsuarioDetailPage({
  params,
  searchParams,
}: {
  params: Promise<{ id: string }>;
  searchParams: Promise<{ creado?: string }>;
}) {
  const { profile: actor } = await requireStaff();
  const { id } = await params;
  const { creado } = await searchParams;

  const user = await getProfileById(id);

  if (!user) {
    notFound();
  }

  if (actor.rol === "joven") {
    redirect(`/usuarios/${user.id}/ficha`);
  }

  if (
    actor.rol === "adulto" &&
    (user.rol !== "joven" || user.unidad_id !== actor.unidad_id)
  ) {
    notFound();
  }

  const [unidades, equipos] = await Promise.all([
    listUnidadesOptions(actor),
    listEquiposOptions(actor),
  ]);
  const isAdmin = actor.rol === "admin";

  return (
    <div className="space-y-6">
      <PageHeader
        title={fullName(user)}
        description={[
          user.email,
          unidadLabel(user.unidad),
          user.subgrupo?.nombre,
        ]
          .filter(Boolean)
          .join(" · ")}
        actions={
          <div className="flex flex-wrap items-center gap-2">
            {user.rol === "joven" ? (
              <Link
                href={`/usuarios/${user.id}/ficha`}
                className={buttonClasses({ size: "sm" })}
              >
                Ver ficha
              </Link>
            ) : null}
            <Link
              href="/usuarios"
              className={buttonClasses({ variant: "outline", size: "sm" })}
            >
              <ArrowLeft className="h-4 w-4" />
              Volver
            </Link>
          </div>
        }
      />

      {creado ? (
        <Alert tone="success">
          Usuario creado. Comparte la contraseña temporal por un canal seguro.
        </Alert>
      ) : null}

      <div className="grid gap-4 lg:grid-cols-[320px_1fr]">
        <Card className="h-fit">
          <CardContent className="space-y-5 py-6">
            <div className="flex items-center gap-3">
              <span className="flex h-12 w-12 items-center justify-center rounded-full bg-secondary text-sm font-semibold text-secondary-foreground">
                {initials(user)}
              </span>
              <div className="min-w-0">
                <p className="truncate font-semibold">{fullName(user)}</p>
                <p className="flex items-center gap-1 truncate text-xs text-muted-foreground">
                  <Mail className="h-3 w-3" />
                  {user.email}
                </p>
              </div>
            </div>

            <div className="flex flex-wrap gap-1">
              <Badge tone={user.rol === "admin" ? "brand" : "neutral"}>
                {ROL_LABEL[user.rol]}
              </Badge>
              {user.rol === "joven" && user.es_lider ? (
                <Badge tone="info">{liderLabel(user.unidad?.tipo)}</Badge>
              ) : null}
              {user.unidad ? (
                <Badge tone={user.unidad.es_staff ? "warning" : "neutral"}>
                  {unidadLabel(user.unidad)}
                </Badge>
              ) : null}
              <Badge tone={user.activo ? "success" : "warning"}>
                {user.activo ? "Activo" : "Inactivo"}
              </Badge>
            </div>

            <dl className="space-y-2 border-t border-border pt-4 text-sm">
              <div className="flex justify-between gap-3">
                <dt className="text-muted-foreground">Unidad</dt>
                <dd className="text-right font-medium">
                  {unidadLabel(user.unidad)}
                </dd>
              </div>
              <div className="flex justify-between gap-3">
                <dt className="text-muted-foreground">Pequeño equipo</dt>
                <dd className="text-right font-medium">
                  {user.subgrupo?.nombre ?? "—"}
                </dd>
              </div>
              {user.rol === "joven" ? (
                <div className="flex justify-between gap-3">
                  <dt className="text-muted-foreground">Liderazgo</dt>
                  <dd className="text-right font-medium">
                    {user.es_lider ? liderLabel(user.unidad?.tipo) : "No"}
                  </dd>
                </div>
              ) : null}
              <div className="flex justify-between gap-3">
                <dt className="text-muted-foreground">Nacimiento</dt>
                <dd className="text-right font-medium">
                  {formatDate(user.fecha_nacimiento)}
                </dd>
              </div>
              <div className="flex justify-between gap-3">
                <dt className="text-muted-foreground">Alta</dt>
                <dd className="text-right font-medium">
                  {formatDate(user.created_at)}
                </dd>
              </div>
            </dl>

            {!isAdmin ? (
              <p className="flex gap-2 rounded-lg bg-muted px-3 py-2 text-xs text-muted-foreground">
                <ShieldCheck className="mt-0.5 h-4 w-4 shrink-0" />
                Como adulto puedes activar al joven y asignarle equipo dentro de
                tu unidad. El rol, la unidad, el liderazgo y el email los
                administra el equipo de Bitácora.
              </p>
            ) : null}
          </CardContent>
        </Card>

        <div className="space-y-4">
          <Card>
            <CardHeader>
              <CardTitle>
                {isAdmin ? "Datos del usuario" : "Gestión del joven"}
              </CardTitle>
              <CardDescription>
                {isAdmin
                  ? "Los cambios de rol, unidad, equipo y liderazgo se registran en auditoría."
                  : "Solo se pueden modificar el estado y el pequeño equipo."}
              </CardDescription>
            </CardHeader>
            <CardContent>
              {isAdmin ? (
                <AdminUserForm
                  mode="edit"
                  user={user}
                  unidades={unidades}
                  equipos={equipos}
                />
              ) : (
                <AdultUserForm user={user} equipos={equipos} />
              )}
            </CardContent>
          </Card>

          {isAdmin ? (
            <Card>
              <CardHeader>
                <CardTitle>Contraseña</CardTitle>
                <CardDescription>
                  Asigna una contraseña temporal si el usuario no puede ingresar.
                </CardDescription>
              </CardHeader>
              <CardContent>
                <ResetPasswordForm userId={user.id} />
              </CardContent>
            </Card>
          ) : null}
        </div>
      </div>
    </div>
  );
}
