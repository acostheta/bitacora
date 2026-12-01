-- Bitácora — El admin puede leer evidencias de todas las ramas
-- Cambia la regla anterior: el admin ya no queda fuera de la galería.
-- Sigue sin poder crear, editar ni eliminar evidencias.

begin;

create or replace function public.puede_ver_evidencia(p_joven_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select
    public.is_admin()
    or auth.uid() = p_joven_id
    or (
      public.current_rol() = 'adulto'
      and exists (
        select 1
        from public.profiles p
        where p.id = p_joven_id
          and p.rama = public.current_rama()
      )
    );
$$;

comment on function public.puede_ver_evidencia(uuid) is
  'Autor, adulto de la misma rama o admin. El admin solo lee.';

-- El bucket es privado: sin esta política el admin vería la fila pero no el archivo.
drop policy if exists "evidencias_media_select_own_or_adulto"
  on storage.objects;

create policy "evidencias_media_select_own_or_adulto"
on storage.objects for select
to authenticated
using (
  bucket_id = 'evidencias-media'
  and (
    (storage.foldername(name))[1] = auth.uid()::text
    or public.is_admin()
    or (
      public.is_adulto()
      and exists (
        select 1
        from public.profiles p
        where p.id::text = (storage.foldername(name))[1]
          and p.rama = public.current_rama()
      )
    )
  )
);

commit;
