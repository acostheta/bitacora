import { Compass } from "lucide-react";

import { logoutAction } from "@/app/actions";
import { NavLinks } from "@/components/layout/nav-links";
import { Sidebar } from "@/components/layout/sidebar";
import { Button } from "@/components/ui/button";
import { requireStaff } from "@/lib/auth/session";
import { navItemsFor } from "@/lib/nav";
import { liderLabel } from "@/lib/types";

export default async function PanelLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const { profile } = await requireStaff();
  const items = navItemsFor(profile);

  return (
    <div className="min-h-screen lg:grid lg:grid-cols-[260px_1fr]">
      <Sidebar profile={profile} items={items} />

      <div className="flex min-h-screen min-w-0 flex-col">
        <header className="sticky top-0 z-20 border-b border-border bg-background/95 backdrop-blur lg:hidden">
          <div className="flex items-center justify-between px-4 py-3">
            <div className="flex items-center gap-2">
              <span className="flex h-8 w-8 items-center justify-center rounded-lg bg-primary text-primary-foreground">
                <Compass className="h-4 w-4" />
              </span>
              <div>
                <p className="text-sm font-semibold leading-tight">Bitácora</p>
                <p className="text-[11px] text-muted-foreground">
                  {profile.rol === "admin"
                    ? "Administración"
                    : profile.rol === "joven"
                      ? liderLabel(profile.unidad?.tipo)
                      : "Adultos"}
                </p>
              </div>
            </div>
            <form action={logoutAction}>
              <Button type="submit" variant="ghost" size="sm">
                Salir
              </Button>
            </form>
          </div>
          <NavLinks items={items} variant="mobile" />
        </header>

        <main className="mx-auto w-full max-w-7xl flex-1 px-4 py-6 sm:px-6 lg:px-8 lg:py-8">
          {children}
        </main>
      </div>
    </div>
  );
}
