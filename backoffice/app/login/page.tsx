import { redirect } from "next/navigation";
import { Compass } from "lucide-react";

import { LoginForm } from "@/app/login/login-form";
import { getSession } from "@/lib/auth/session";
import { safeRedirect } from "@/lib/auth/redirects";

export const metadata = { title: "Ingresar" };

export default async function LoginPage({
  searchParams,
}: {
  searchParams: Promise<{ redirect?: string }>;
}) {
  const session = await getSession();

  if (session.user) {
    redirect("/");
  }

  const params = await searchParams;
  const redirectTo = safeRedirect(params.redirect);

  return (
    <main className="grid min-h-screen lg:grid-cols-[1.05fr_1fr]">
      <section className="relative hidden flex-col justify-between overflow-hidden bg-primary p-10 text-primary-foreground lg:flex">
        <div
          aria-hidden
          className="absolute -right-24 -top-24 h-80 w-80 rounded-full bg-white/10 blur-2xl"
        />
        <div
          aria-hidden
          className="absolute -bottom-24 -left-16 h-72 w-72 rounded-full bg-black/10 blur-2xl"
        />

        <div className="relative flex items-center gap-3">
          <span className="flex h-10 w-10 items-center justify-center rounded-xl bg-white/15">
            <Compass className="h-6 w-6" />
          </span>
          <div>
            <p className="text-sm font-semibold uppercase tracking-[0.2em] opacity-80">
              Bitácora
            </p>
            <p className="text-xs opacity-70">Adelanto Progresivo Scout</p>
          </div>
        </div>

        <div className="relative max-w-md space-y-4">
          <h1 className="text-4xl font-semibold leading-tight">
            Administración de la ruta scout.
          </h1>
          <p className="text-sm leading-relaxed text-white/80">
            Gestioná jóvenes, subgrupos y catálogo. Los adultos de cada rama
            revisan las evidencias de su unidad en modo lectura.
          </p>
        </div>

        <p className="relative text-xs text-white/60">
          Asociación de Scouts de Venezuela · Uso interno
        </p>
      </section>

      <section className="flex items-center justify-center px-5 py-12">
        <div className="w-full max-w-sm space-y-8">
          <div className="space-y-2 lg:hidden">
            <div className="flex items-center gap-2 text-primary">
              <Compass className="h-6 w-6" />
              <span className="text-lg font-semibold">Bitácora</span>
            </div>
          </div>

          <div className="space-y-2">
            <h2 className="text-2xl font-semibold tracking-tight">Ingresar</h2>
            <p className="text-sm text-muted-foreground">
              Usa una cuenta de administrador, adulto o joven líder (guía o
              coordinador). Los jóvenes sin liderazgo no tienen acceso.
            </p>
          </div>

          <LoginForm redirectTo={redirectTo} />

          <p className="text-xs text-muted-foreground">
            Si tu cuenta está inactiva o no puedes ingresar, contacta al
            administrador del proyecto.
          </p>
        </div>
      </section>
    </main>
  );
}
