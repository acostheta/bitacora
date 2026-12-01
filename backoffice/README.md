# Bitácora · Backoffice

Aplicación web (Next.js + TypeScript) para administradores y adultos de Bitácora. Se conecta al mismo proyecto Supabase que la app Flutter.

## Arranque

```powershell
# Desde la raíz del repo
python scripts/setup_backoffice_env.py

cd backoffice
npm install
npm run dev
```

Atajo: `.\scripts\run_backoffice.ps1` desde la raíz.

Abrir <http://localhost:3000>.

## Comandos

```powershell
npm run dev
npm run lint
npm test
npm run build
npm start
```

## Documentación

La arquitectura, roles, permisos, seguridad y migraciones están en
[`../docs/07_BACKOFFICE.md`](../docs/07_BACKOFFICE.md).

## Variables

`backoffice/.env.local` (ignorado por Git):

```text
NEXT_PUBLIC_SUPABASE_URL=
NEXT_PUBLIC_SUPABASE_ANON_KEY=
SUPABASE_SERVICE_ROLE_KEY=
```

La `service_role` solo se usa en el servidor. Nunca debe llegar al navegador.
