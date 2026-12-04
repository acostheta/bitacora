import { csvFilename, csvResponse } from "@/features/reportes/csv";
import { getUsuariosReporte } from "@/features/reportes/queries";
import { getSession } from "@/lib/auth/session";

export const dynamic = "force-dynamic";

export async function GET() {
  const session = await getSession();
  const profile = session.profile;

  if (!session.user || !profile || !profile.activo) {
    return new Response("No autorizado", { status: 401 });
  }

  const permitido =
    profile.rol === "admin" ||
    profile.rol === "adulto" ||
    (profile.rol === "joven" && profile.es_lider);

  if (!permitido || (profile.rol !== "admin" && profile.unidad?.es_staff)) {
    return new Response("Sin acceso", { status: 403 });
  }

  try {
    const rows = await getUsuariosReporte(profile);
    return csvResponse(csvFilename("bitacora-usuarios"), rows);
  } catch (error) {
    console.error("Error generando reporte de usuarios", error);
    return new Response("No se pudo generar el reporte.", { status: 500 });
  }
}
