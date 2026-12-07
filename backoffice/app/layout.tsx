import type { Metadata } from "next";

import "./globals.css";

export const metadata: Metadata = {
  title: {
    default: "Bitácora · Administración",
    template: "%s · Bitácora",
  },
  description: "Backoffice de Bitácora para administradores y adultos.",
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    // Algunas extensiones del navegador inyectan atributos en <html>/<body>
    // antes de la hidratación. No son parte de la app.
    <html lang="es" suppressHydrationWarning>
      <body suppressHydrationWarning>{children}</body>
    </html>
  );
}
