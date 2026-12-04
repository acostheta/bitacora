import { csvFilename, csvResponse, slug } from "@/features/reportes/csv";
import { filasFicha } from "@/features/reportes/queries";
import { getLogrosJoven } from "@/features/logros/queries";
import { getProgresoJoven } from "@/features/progreso/queries";
import { getProfileById } from "@/features/usuarios/queries";
import { getSession } from "@/lib/auth/session";
import { fullName } from "@/lib/utils";

export const dynamic = "force-dynamic";

export async function GET(
  _request: Request,
  { params }: { params: Promise<{ id: string }> },
) {
  const session = await getSession();
  const actor = session.profile;

  if (!session.user || !actor || !actor.activo) {
    return new Response("No autorizado", { status: 401 });
  }

  const esLider = actor.rol === "joven" && actor.es_lider;
  if (actor.rol !== "admin" && actor.rol !== "adulto" && !esLider) {
    return new Response("Sin acceso", { status: 403 });
  }

  const { id } = await params;
  const joven = await getProfileById(id);

  if (!joven || joven.rol !== "joven") {
    return new Response("Joven no encontrado", { status: 404 });
  }

  if (actor.rol === "adulto" && joven.unidad_id !== actor.unidad_id) {
    return new Response("Joven no encontrado", { status: 404 });
  }

  if (actor.rol === "joven" && joven.subgrupo_id !== actor.subgrupo_id) {
    return new Response("Joven no encontrado", { status: 404 });
  }

  try {
    const [data, logros] = await Promise.all([
      getProgresoJoven(id),
      getLogrosJoven(id, joven.rama),
    ]);

    if (!data) {
      return new Response("Joven no encontrado", { status: 404 });
    }

    return csvResponse(
      csvFilename(`bitacora-ficha-${slug(fullName(joven))}`),
      filasFicha(data, logros),
    );
  } catch (error) {
    console.error("Error generando la ficha CSV", error);
    return new Response("No se pudo generar el reporte.", { status: 500 });
  }
}
