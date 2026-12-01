import Link from "next/link";
import { notFound } from "next/navigation";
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
  listSubgrupoOptions,
} from "@/features/usuarios/queries";
import { requireStaff } from "@/lib/auth/session";
import { RAMA_LABEL, ROL_LABEL } from "@/lib/types";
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

  if (
    actor.rol === "adulto" &&
    (user.rol !== "joven" || user.rama !== actor.rama)
  ) {
    notFound();
  }

  const subgrupos = await listSubgrupoOptions(actor);
  const isAdmin = actor.rol === "admin";

  return (
    <div className="space-y-6">
      <PageHeader
        title={fullName(user)}
        description={user.email}
        actions={
          <div className="flex flex-wrap items-center gap-2">
            {user.rol === "joven" ? (
              <>
                <Link
                  href={`/evidencias?joven=${user.id}`}
                  className={buttonClasses({ variant: "outline", size: "sm" })}
                >
                  Ver evidencias
                </Link>
                <Link
                  href={`/usuarios/${user.id}/progreso`}
                  className={buttonClasses({ size: "sm" })}
                >
                  Ver progreso
                </Link>
              </>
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
          Usuario creado. Compartí la contraseña temporal por un canal seguro.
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
              {user.rama ? (
                <Badge tone="info">{RAMA_LABEL[user.rama]}</Badge>
              ) : null}
              <Badge tone={user.activo ? "success" : "warning"}>
                {user.activo ? "Activo" : "Inactivo"}
              </Badge>
            </div>

            <dl className="space-y-2 border-t border-border pt-4 text-sm">
              <div className="flex justify-between gap-3">
                <dt className="text-muted-foreground">Subgrupo</dt>
                <dd className="text-right font-medium">
                  {user.subgrupo?.nombre ?? "—"}
                </dd>
              </div>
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
                Como adulto podés activar al joven y asignarle subgrupo. El rol,
                la rama y el email los administra el equipo de Bitácora.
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
                  ? "Los cambios de rol y estado se registran en auditoría."
                  : "Solo se pueden modificar el estado y el subgrupo."}
              </CardDescription>
            </CardHeader>
            <CardContent>
              {isAdmin ? (
                <AdminUserForm mode="edit" user={user} subgrupos={subgrupos} />
              ) : (
                <AdultUserForm user={user} subgrupos={subgrupos} />
              )}
            </CardContent>
          </Card>

          {isAdmin ? (
            <Card>
              <CardHeader>
                <CardTitle>Contraseña</CardTitle>
                <CardDescription>
                  Asigná una contraseña temporal si el usuario no puede ingresar.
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
