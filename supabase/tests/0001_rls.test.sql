-- Bitácora — Pruebas de RLS con pgTAP
-- Requiere: supabase test db
-- Simula usuarios con request.jwt.claims y el rol authenticated.

begin;

select plan(15);

-- ============================================================
-- Datos de prueba
-- ============================================================

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values
  ('11111111-1111-1111-1111-111111111111', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'joven1@test.dev', 'x', now(), '{}'::jsonb, '{"nombres":"Joven","apellidos":"Uno"}'::jsonb, now(), now()),
  ('22222222-2222-2222-2222-222222222222', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'joven2@test.dev', 'x', now(), '{}'::jsonb, '{"nombres":"Joven","apellidos":"Dos"}'::jsonb, now(), now()),
  ('33333333-3333-3333-3333-333333333333', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'adulto.tropa@test.dev', 'x', now(), '{}'::jsonb, '{"nombres":"Adulto","apellidos":"Tropa"}'::jsonb, now(), now()),
  ('44444444-4444-4444-4444-444444444444', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'adulto.manada@test.dev', 'x', now(), '{}'::jsonb, '{"nombres":"Adulto","apellidos":"Manada"}'::jsonb, now(), now()),
  ('55555555-5555-5555-5555-555555555555', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'admin@test.dev', 'x', now(), '{}'::jsonb, '{"nombres":"Admin","apellidos":"Test"}'::jsonb, now(), now()),
  ('66666666-6666-6666-6666-666666666666', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'joven.comunidad@test.dev', 'x', now(), '{}'::jsonb, '{"nombres":"Joven","apellidos":"Comunidad"}'::jsonb, now(), now());

insert into public.subgrupos (nombre, tipo, rama)
values
  ('Patrulla Test', 'patrulla', 'tropa'),
  ('Equipo Test', 'equipo', 'comunidad');

update public.profiles
set rol = 'joven', rama = 'tropa', activo = true,
    subgrupo_id = (select id from public.subgrupos where nombre = 'Patrulla Test')
where id = '11111111-1111-1111-1111-111111111111';

update public.profiles
set rol = 'joven', rama = 'tropa', activo = true,
    subgrupo_id = (select id from public.subgrupos where nombre = 'Patrulla Test')
where id = '22222222-2222-2222-2222-222222222222';

update public.profiles
set rol = 'adulto', rama = 'tropa', activo = true, subgrupo_id = null
where id = '33333333-3333-3333-3333-333333333333';

update public.profiles
set rol = 'adulto', rama = 'manada', activo = true, subgrupo_id = null
where id = '44444444-4444-4444-4444-444444444444';

update public.profiles
set rol = 'admin', rama = null, activo = true, subgrupo_id = null
where id = '55555555-5555-5555-5555-555555555555';

update public.profiles
set rol = 'joven', rama = 'comunidad', activo = true,
    subgrupo_id = (select id from public.subgrupos where nombre = 'Equipo Test')
where id = '66666666-6666-6666-6666-666666666666';

with etapa as (
  insert into public.etapas (rama, codigo, nombre, orden)
  values ('tropa', 'test_tropa', 'Tropa Test', 99)
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden)
select id, 'Grupo Test', 'Prueba Tropa 1', 'Prueba de test', 'basico', 1, 1 from etapa;

with etapa as (
  insert into public.etapas (rama, codigo, nombre, orden)
  values ('tropa', 'test_tropa_2', 'Tropa Test 2', 100)
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden)
select id, 'Grupo Test', 'Prueba Tropa 2', 'Prueba de test 2', 'basico', 1, 1 from etapa;

with etapa as (
  insert into public.etapas (rama, codigo, nombre, orden)
  values ('manada', 'test_manada', 'Manada Test', 99)
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden)
select id, 'Grupo Test', 'Prueba Manada', 'Prueba de test manada', 'basico', 1, 1 from etapa;

insert into public.evidencias (joven_id, prueba_id, media_path, media_tipo, descripcion)
select
  '11111111-1111-1111-1111-111111111111',
  p.id,
  '11111111-1111-1111-1111-111111111111/evidencia-test.jpg',
  'foto',
  'Evidencia de prueba'
from public.pruebas p
where p.nombre = 'Prueba Tropa 1';

-- ============================================================
-- Tests
-- ============================================================

-- El joven ve su propia evidencia.
select set_config(
  'request.jwt.claims',
  '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}',
  true
);
set local role authenticated;
select is(
  (select count(*) from public.evidencias),
  1::bigint,
  'Joven ve su propia evidencia'
);
reset role;

-- El joven no ve evidencias ajenas.
select set_config(
  'request.jwt.claims',
  '{"sub":"22222222-2222-2222-2222-222222222222","role":"authenticated"}',
  true
);
set local role authenticated;
select is(
  (select count(*) from public.evidencias),
  0::bigint,
  'Joven no ve evidencias ajenas'
);
reset role;

-- El adulto de Tropa ve la evidencia de su rama.
select set_config(
  'request.jwt.claims',
  '{"sub":"33333333-3333-3333-3333-333333333333","role":"authenticated"}',
  true
);
set local role authenticated;
select is(
  (select count(*) from public.evidencias),
  1::bigint,
  'Adulto de Tropa ve evidencias de su rama'
);
reset role;

-- El adulto de Manada no ve evidencias de Tropa.
select set_config(
  'request.jwt.claims',
  '{"sub":"44444444-4444-4444-4444-444444444444","role":"authenticated"}',
  true
);
set local role authenticated;
select is(
  (select count(*) from public.evidencias),
  0::bigint,
  'Adulto de Manada no ve evidencias de Tropa'
);
reset role;

-- El admin no ve evidencias.
select set_config(
  'request.jwt.claims',
  '{"sub":"55555555-5555-5555-5555-555555555555","role":"authenticated"}',
  true
);
set local role authenticated;
select is(
  (select count(*) from public.evidencias),
  0::bigint,
  'Admin no ve evidencias'
);
reset role;

-- Comunidad no ve etapas.
select set_config(
  'request.jwt.claims',
  '{"sub":"66666666-6666-6666-6666-666666666666","role":"authenticated"}',
  true
);
set local role authenticated;
select is(
  (select count(*) from public.etapas),
  0::bigint,
  'Comunidad no ve etapas'
);
reset role;

-- Joven de Tropa ve etapas de Tropa.
select set_config(
  'request.jwt.claims',
  '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}',
  true
);
set local role authenticated;
select is(
  (select count(*) from public.etapas where codigo in ('test_tropa', 'test_tropa_2')),
  2::bigint,
  'Joven de Tropa ve etapas de Tropa'
);

-- Joven puede insertar su propia evidencia.
select lives_ok(
  $$
    insert into public.evidencias (joven_id, prueba_id, media_path, media_tipo, descripcion)
    select
      '11111111-1111-1111-1111-111111111111',
      p.id,
      '11111111-1111-1111-1111-111111111111/evidencia-2.jpg',
      'foto',
      'Otra evidencia'
    from public.pruebas p
    where p.nombre = 'Prueba Tropa 2'
  $$,
  'Joven puede insertar su propia evidencia'
);
reset role;

-- Joven no puede insertar evidencia para otro joven.
select set_config(
  'request.jwt.claims',
  '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}',
  true
);
set local role authenticated;
select throws_ok(
  $$
    insert into public.evidencias (joven_id, prueba_id, media_path, media_tipo, descripcion)
    select
      '22222222-2222-2222-2222-222222222222',
      p.id,
      '22222222-2222-2222-2222-222222222222/evidencia.jpg',
      'foto',
      'Evidencia ajena'
    from public.pruebas p
    where p.nombre = 'Prueba Tropa 2'
  $$,
  'P0001',
  null,
  'Joven no puede insertar evidencia para otro joven'
);
reset role;

-- Joven no puede insertar evidencia de otra rama.
select set_config(
  'request.jwt.claims',
  '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}',
  true
);
set local role authenticated;
select throws_ok(
  $$
    insert into public.evidencias (joven_id, prueba_id, media_path, media_tipo, descripcion)
    select
      '11111111-1111-1111-1111-111111111111',
      p.id,
      '11111111-1111-1111-1111-111111111111/evidencia-manada.jpg',
      'foto',
      'Evidencia de otra rama'
    from public.pruebas p
    where p.nombre = 'Prueba Manada'
  $$,
  'P0001',
  null,
  'Joven no puede insertar evidencia de otra rama'
);
reset role;

-- Joven puede actualizar su propia evidencia.
select set_config(
  'request.jwt.claims',
  '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}',
  true
);
set local role authenticated;
select lives_ok(
  $$
    update public.evidencias
    set descripcion = 'Descripción actualizada'
    where joven_id = '11111111-1111-1111-1111-111111111111'
  $$,
  'Joven puede actualizar su propia evidencia'
);
reset role;

-- Joven no puede actualizar evidencia ajena.
select set_config(
  'request.jwt.claims',
  '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}',
  true
);
set local role authenticated;
select is(
  (
    with actualizadas as (
      update public.evidencias
      set descripcion = 'Intento ajeno'
      where joven_id = '22222222-2222-2222-2222-222222222222'
      returning 1
    )
    select count(*) from actualizadas
  ),
  0::bigint,
  'Joven no puede actualizar evidencia ajena'
);
reset role;

-- Joven de Comunidad no puede registrar evidencia.
select set_config(
  'request.jwt.claims',
  '{"sub":"66666666-6666-6666-6666-666666666666","role":"authenticated"}',
  true
);
set local role authenticated;
select throws_ok(
  $$
    insert into public.evidencias (joven_id, prueba_id, media_path, media_tipo, descripcion)
    select
      '66666666-6666-6666-6666-666666666666',
      p.id,
      '66666666-6666-6666-6666-666666666666/evidencia.jpg',
      'foto',
      'Evidencia de comunidad'
    from public.pruebas p
    where p.nombre = 'Prueba Tropa 1'
  $$,
  'P0001',
  null,
  'Joven de Comunidad no puede registrar evidencia'
);
reset role;

-- Admin puede crear una etapa.
select set_config(
  'request.jwt.claims',
  '{"sub":"55555555-5555-5555-5555-555555555555","role":"authenticated"}',
  true
);
set local role authenticated;
select lives_ok(
  $$
    insert into public.etapas (rama, codigo, nombre, orden)
    values ('tropa', 'test_admin', 'Etapa Admin', 101)
  $$,
  'Admin puede crear una etapa'
);
reset role;

-- Joven no puede crear una etapa.
select set_config(
  'request.jwt.claims',
  '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}',
  true
);
set local role authenticated;
select throws_ok(
  $$
    insert into public.etapas (rama, codigo, nombre, orden)
    values ('tropa', 'test_joven', 'Etapa Joven', 102)
  $$,
  '42501',
  null,
  'Joven no puede crear una etapa'
);
reset role;

select * from finish();
rollback;
