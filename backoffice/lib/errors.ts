export function humanizeDbError(message: string | null | undefined): string {
  const raw = (message ?? "").trim();
  const m = raw.toLowerCase();

  if (!raw) return "Ocurrió un error inesperado.";

  if (m.includes("profiles_email_unique") || (m.includes("duplicate") && m.includes("email"))) {
    return "Ya existe un perfil con ese email.";
  }

  if (m.includes("profiles_rol_rama_check")) {
    return "La combinación de rol, rama y subgrupo no es válida.";
  }

  if (m.includes("subgrupos_rama_tipo_nombre_unique")) {
    return "Ya existe un subgrupo con ese nombre en la misma rama.";
  }

  if (m.includes("subgrupos_tipo_rama_check")) {
    return "El tipo de equipo no coincide con la rama de la unidad.";
  }

  if (m.includes("unidades_nombre_unique")) {
    return "Ya existe una unidad con ese nombre.";
  }

  if (m.includes("unidades_staff_unique")) {
    return "Ya existe una unidad de tipo Soporte.";
  }

  if (m.includes("subgrupos_unidad_nombre_unique")) {
    return "Ya existe un equipo con ese nombre en la unidad.";
  }

  if (m.includes("subgrupos_sin_asignar_unique")) {
    return "La unidad ya tiene un equipo Sin asignar.";
  }

  if (m.includes("profiles_unidad_id_fkey")) {
    return "No se puede eliminar la unidad porque tiene miembros.";
  }

  if (m.includes("etapas_rama_codigo_unique")) {
    return "Ya existe una etapa con ese código en la rama.";
  }

  if (m.includes("etapas_rama_orden_unique")) {
    return "Ya existe una etapa con ese orden en la rama.";
  }

  if (m.includes("pruebas_etapa_grupo_nombre_unique")) {
    return "Ya existe una prueba con ese nombre en el mismo grupo.";
  }

  if (m.includes("pruebas_etapa_orden_unique")) {
    return "Ya existe una prueba con ese orden en la etapa.";
  }

  if (m.includes("violates foreign key constraint")) {
    return "No se puede eliminar porque tiene registros asociados (por ejemplo, evidencias o jóvenes).";
  }

  if (m.includes("row-level security")) {
    return "No tienes permiso para esta acción.";
  }

  if (m.includes("jwt") || m.includes("session")) {
    return "Tu sesión expiró. Vuelve a iniciar sesión.";
  }

  return raw;
}

export function humanizeAuthError(message: string | null | undefined): string {
  const raw = (message ?? "").trim();
  const m = raw.toLowerCase();

  if (!raw) return "No se pudo completar la operación en Auth.";

  if (m.includes("already been registered") || m.includes("already exists")) {
    return "Ya existe una cuenta con ese email.";
  }

  if (m.includes("password") && m.includes("least")) {
    return "La contraseña es demasiado corta.";
  }

  if (m.includes("invalid email") || m.includes("unable to validate email")) {
    return "El email no es válido.";
  }

  if (m.includes("rate limit")) {
    return "Se hicieron demasiados intentos. Espera un momento y vuelve a probar.";
  }

  return raw;
}
