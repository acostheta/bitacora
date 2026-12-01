import Link from "next/link";
import { ArrowLeft } from "lucide-react";

import { buttonClasses } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { PageHeader } from "@/components/ui/page-header";
import { AdminUserForm } from "@/features/usuarios/components/admin-user-form";
import { listSubgrupoOptions } from "@/features/usuarios/queries";
import { requireAdmin } from "@/lib/auth/session";

export const metadata = { title: "Nuevo usuario" };

export default async function NuevoUsuarioPage() {
  const { profile } = await requireAdmin();
  const subgrupos = await listSubgrupoOptions(profile);

  return (
    <div className="space-y-6">
      <PageHeader
        title="Nuevo usuario"
        description="Crea la cuenta en Supabase Auth y completa el perfil de Bitácora."
        actions={
          <Link
            href="/usuarios"
            className={buttonClasses({ variant: "outline", size: "sm" })}
          >
            <ArrowLeft className="h-4 w-4" />
            Volver
          </Link>
        }
      />

      <Card>
        <CardHeader>
          <CardTitle>Datos de la cuenta</CardTitle>
          <CardDescription>
            El email debe ser único. La contraseña es temporal: el usuario puede
            cambiarla desde la app.
          </CardDescription>
        </CardHeader>
        <CardContent>
          <AdminUserForm mode="create" subgrupos={subgrupos} />
        </CardContent>
      </Card>
    </div>
  );
}
