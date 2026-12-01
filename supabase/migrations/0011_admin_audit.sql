-- Bitácora — Auditoría del backoffice
-- Registra altas, cambios sensibles y resets de contraseña.
-- Solo se inserta desde el servidor con service_role; RLS solo permite leer al admin.

begin;

create table if not exists public.admin_audit_log (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references public.profiles (id) on delete set null,
  actor_email text,
  accion text not null check (length(btrim(accion)) > 0),
  entidad text not null check (length(btrim(entidad)) > 0),
  entidad_id text,
  detalle jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists admin_audit_log_created_idx
  on public.admin_audit_log (created_at desc);

create index if not exists admin_audit_log_actor_idx
  on public.admin_audit_log (actor_id);

alter table public.admin_audit_log enable row level security;

drop policy if exists "admin_audit_select_admin" on public.admin_audit_log;
create policy "admin_audit_select_admin"
on public.admin_audit_log for select
to authenticated
using (public.is_admin());

grant select on public.admin_audit_log to authenticated;
revoke all on public.admin_audit_log from anon;

comment on table public.admin_audit_log is
  'Registro de acciones del backoffice. Inserciones solo con service_role.';

commit;
