import Link from "next/link";
import { ShieldAlert } from "lucide-react";

import { logoutAction } from "@/app/actions";
import { Button, buttonClasses } from "@/components/ui/button";
import { Card, CardContent } from "@/components/ui/card";
import { getSession } from "@/lib/auth/session";

const MOTIVOS: Record<string, { titulo: string; detalle: string }> = {
  rol: {
    titulo: "Esta cuenta no tiene acceso al backoffice",
    detalle:
      "El backoffice es solo para administradores y adultos. Las cuentas de jóvenes usan la app móvil.",
  },
  perfil: {
    titulo: "Tu usuario no tiene perfil",
    detalle:
      "El usuario existe en Auth pero no tiene perfil en Bitácora. Pedile al administrador que lo cree o lo repare.",
  },
  inactivo: {
    titulo: "Tu cuenta está inactiva",
    detalle:
      "Un administrador debe activar tu cuenta para que puedas ingresar.",
  },
  permiso: {
    titulo: "No tienes permiso para esta sección",
    detalle: "Esta pantalla está reservada para administradores o adultos.",
  },
  staff: {
    titulo: "Esta cuenta pertenece a Staff",
    detalle:
      "La unidad Staff es privada y solo la administra el equipo de Bitácora.",
  },
};

export const metadata = { title: "Sin acceso" };

export default async function SinAccesoPage({
  searchParams,
}: {
  searchParams: Promise<{ motivo?: string }>;
}) {
  const session = await getSession();
  const params = await searchParams;
  const motivo = MOTIVOS[params.motivo ?? ""] ?? {
    titulo: "No pudimos mostrarte esta pantalla",
    detalle: "Vuelve al inicio o inicia sesión con otra cuenta.",
  };

  return (
    <main className="flex min-h-screen items-center justify-center px-5 py-12">
      <Card className="w-full max-w-lg">
        <CardContent className="space-y-5 py-8">
          <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-secondary text-primary">
            <ShieldAlert className="h-6 w-6" />
          </span>

          <div className="space-y-2">
            <h1 className="text-xl font-semibold tracking-tight">
              {motivo.titulo}
            </h1>
            <p className="text-sm text-muted-foreground">{motivo.detalle}</p>
            {session.profile ? (
              <p className="text-xs text-muted-foreground">
                Sesión: {session.profile.email} · {session.profile.rol}
              </p>
            ) : null}
          </div>

          <div className="flex flex-wrap items-center gap-2">
            <Link href="/" className={buttonClasses({ variant: "outline" })}>
              Volver al inicio
            </Link>
            <form action={logoutAction}>
              <Button type="submit" variant="ghost">
                Cerrar sesión
              </Button>
            </form>
          </div>
        </CardContent>
      </Card>
    </main>
  );
}
