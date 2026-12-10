import { Compass } from "lucide-react";

import { logoutAction } from "@/app/actions";
import { NavLinks } from "@/components/layout/nav-links";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import type { NavItem } from "@/lib/nav";
import {
  RAMA_LABEL,
  ROL_LABEL,
  liderLabel,
  type Profile,
} from "@/lib/types";
import { fullName, initials } from "@/lib/utils";

export function Sidebar({
  profile,
  items,
}: {
  profile: Profile;
  items: NavItem[];
}) {
  return (
    <aside className="sticky top-0 hidden h-screen flex-col border-r border-border bg-card lg:flex">
      <div className="flex items-center gap-3 border-b border-border px-5 py-5">
        <span className="flex h-10 w-10 items-center justify-center rounded-xl bg-primary text-primary-foreground">
          <Compass className="h-5 w-5" />
        </span>
        <div>
          <p className="text-sm font-semibold leading-tight">Bitácora</p>
          <p className="text-xs text-muted-foreground">Backoffice</p>
        </div>
      </div>

      <div className="py-4">
        <p className="px-6 pb-2 text-[11px] font-semibold uppercase tracking-[0.16em] text-muted-foreground">
          Gestión
        </p>
        <NavLinks items={items} />
      </div>

      <div className="mt-auto space-y-3 border-t border-border p-4">
        <div className="flex items-center gap-3">
          <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-secondary text-xs font-semibold text-secondary-foreground">
            {initials(profile)}
          </span>
          <div className="min-w-0">
            <p className="truncate text-sm font-medium">{fullName(profile)}</p>
            <p className="truncate text-xs text-muted-foreground">
              {profile.email}
            </p>
          </div>
        </div>

        <div className="flex flex-wrap gap-1">
          {profile.rol === "joven" && profile.es_lider ? (
            <Badge tone="info">{liderLabel(profile.unidad?.tipo)}</Badge>
          ) : (
            <Badge tone="brand">{ROL_LABEL[profile.rol]}</Badge>
          )}
          {profile.unidad?.es_staff ? (
            <Badge tone="warning">Staff</Badge>
          ) : profile.rama ? (
            <Badge tone="neutral">{RAMA_LABEL[profile.rama]}</Badge>
          ) : null}
          {profile.unidad && !profile.unidad.es_staff ? (
            <Badge tone="neutral">{profile.unidad.nombre}</Badge>
          ) : null}
        </div>

        <form action={logoutAction}>
          <Button type="submit" variant="outline" size="sm" className="w-full">
            Cerrar sesión
          </Button>
        </form>
      </div>
    </aside>
  );
}
