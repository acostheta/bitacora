import type { Rol } from "@/lib/types";

export type NavIcon =
  | "home"
  | "users"
  | "subgrupos"
  | "catalogo"
  | "evidencias"
  | "auditoria";

export type NavItem = {
  href: string;
  label: string;
  icon: NavIcon;
};

export function navItemsFor(rol: Rol): NavItem[] {
  const items: NavItem[] = [
    { href: "/", label: "Inicio", icon: "home" },
    {
      href: "/usuarios",
      label: rol === "adulto" ? "Jóvenes" : "Usuarios",
      icon: "users",
    },
    { href: "/subgrupos", label: "Subgrupos", icon: "subgrupos" },
    { href: "/catalogo", label: "Catálogo", icon: "catalogo" },
    { href: "/evidencias", label: "Evidencias", icon: "evidencias" },
  ];

  if (rol === "admin") {
    items.push({ href: "/auditoria", label: "Auditoría", icon: "auditoria" });
  }

  return items;
}
