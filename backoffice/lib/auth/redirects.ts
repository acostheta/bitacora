const DEFAULT_REDIRECT = "/";

export function safeRedirect(value: string | null | undefined) {
  if (!value) return DEFAULT_REDIRECT;
  if (!value.startsWith("/") || value.startsWith("//")) {
    return DEFAULT_REDIRECT;
  }
  if (value.startsWith("/login")) return DEFAULT_REDIRECT;
  return value;
}

export function homeForRole(rol: string | null | undefined) {
  return rol === "adulto" ? "/evidencias" : "/";
}
