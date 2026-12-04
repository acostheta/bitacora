import type { Profile } from "@/lib/types";

export type NavIcon =
  | "home"
  | "users"
  | "unidades"
  | "catalogo"
  | "evidencias"
  | "auditoria";

export type NavItem = {
  href: string;
  label: string;
  icon: NavIcon;
};

export function navItemsFor(
  profile: Pick<Profile, "rol" | "es_lider">,
): NavItem[] {
  const esLider = profile.rol === "joven" && profile.es_lider;
  const items: NavItem[] = [{ href: "/", label: "Inicio", icon: "home" }];

  if (profile.rol === "admin") {
    items.push({ href: "/unidades", label: "Unidades", icon: "unidades" });
    items.push({ href: "/usuarios", label: "Usuarios", icon: "users" });
    items.push({ href: "/catalogo", label: "Catálogo", icon: "catalogo" });
    items.push({ href: "/evidencias", label: "Evidencias", icon: "evidencias" });
    items.push({ href: "/auditoria", label: "Auditoría", icon: "auditoria" });
    return items;
  }

  if (profile.rol === "adulto") {
    items.push({ href: "/unidades", label: "Mi unidad", icon: "unidades" });
    items.push({ href: "/usuarios", label: "Jóvenes", icon: "users" });
    items.push({ href: "/catalogo", label: "Catálogo", icon: "catalogo" });
    items.push({ href: "/evidencias", label: "Evidencias", icon: "evidencias" });
    return items;
  }

  if (esLider) {
    items.push({ href: "/usuarios", label: "Mi equipo", icon: "users" });
    items.push({ href: "/evidencias", label: "Evidencias", icon: "evidencias" });
  }

  return items;
}
