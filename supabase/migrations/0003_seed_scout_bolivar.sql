-- Bitácora — Scout de Bolívar (máxima insignia de Tropa)
-- Agrega la cuarta etapa del recorrido de Tropa.
-- Es idempotente.

begin;

alter table public.pruebas
  add column if not exists grupo_minimo integer not null default 0;

alter table public.pruebas
  drop constraint if exists pruebas_grupo_minimo_check;

alter table public.pruebas
  add constraint pruebas_grupo_minimo_check check (grupo_minimo >= 0);

comment on column public.pruebas.grupo_minimo is
  'Cantidad mínima de requisitos a completar en el grupo. 0 = todos los básicos.';

with etapa as (
  insert into public.etapas (
    rama,
    codigo,
    nombre,
    descripcion,
    orden,
    es_maxima_insignia,
    insignia_asset
  )
  values (
    'tropa',
    'tropa_scout_bolivar',
    'Scout de Bolívar',
    'Máxima insignia de Tropa. Duración estimada: 6 meses.',
    4,
    true,
    'assets/insignias/tropa/scout_bolivar.jpeg'
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (
  etapa_id,
  grupo,
  nombre,
  descripcion,
  tipo,
  orden,
  grupo_orden,
  grupo_minimo
)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden,
  v.grupo_minimo
from etapa
cross join (values
  (
    'Proyecto de Vida',
    'Proyecto realista',
    'Diseñar un proyecto realista, establecer las metas y las acciones a realizar para cumplirlo, así como los mecanismos que permitirán saber si se cumplieron los objetivos.',
    'basico', 1, 1, 0
  ),
  (
    'Proyecto de Vida',
    'Papel en la comunidad',
    'Desempeñar un papel específico dentro de su comunidad que contribuya al mejoramiento del entorno (Centro de Estudiantes, sociedad bolivariana, agrupación religiosa, etc.).',
    'basico', 2, 1, 0
  ),
  (
    'Proyecto de Vida',
    'Espiritualidad',
    'Fortalecer su espiritualidad a través de la concienciación de los valores de la religión que practica y de la participación activa en la misma.',
    'basico', 3, 1, 0
  ),
  (
    'Proyecto de Vida',
    'Proyecto de vida a dos años',
    'Elaborar un proyecto de vida a dos años basado en sus intereses, habilidades y aspiraciones.',
    'basico', 4, 1, 0
  ),
  (
    'Desarrollo Personal',
    'Cartelera cultural',
    'Elaborar una cartelera exponiendo la importancia de la riqueza de la cultura popular de su región, producto de sus vivencias personales y sus investigaciones de campo.',
    'opcional', 5, 2, 2
  ),
  (
    'Desarrollo Personal',
    'Demostración de oficio',
    'Realizar una demostración del oficio que practique, elaborando algún elemento útil para su casa, escuela o grupo Scout, y enseñarle alguna técnica a alguien (soldadura, carpintería, electricidad, ebanistería, floristería, bordado, costura, tejido, macramé, electrónica, peluquería, plomería, etc.).',
    'opcional', 6, 2, 2
  ),
  (
    'Desarrollo Personal',
    'Actividad artística',
    'Planificar y participar en alguna actividad artística tal como pintura, escultura, teatro u otra de su escogencia.',
    'opcional', 7, 2, 2
  ),
  (
    'Desarrollo Personal',
    'Artículo publicado',
    'Escribir un artículo sobre un tema de su interés y lograr su publicación o divulgación en algún medio de comunicación local (periódico, revista, radio, televisión, folleto, etc.).',
    'opcional', 8, 2, 2
  ),
  (
    'Desarrollo Personal',
    'Visita guiada',
    'Diseñar y realizar una visita guiada para su Patrulla o grupo de amigos a un sitio de interés para ellos.',
    'opcional', 9, 2, 2
  ),
  (
    'Desarrollo Personal',
    'Exhibición o deporte',
    'Invitar a su Patrulla a una exhibición o a practicar el deporte de su preferencia.',
    'opcional', 10, 2, 2
  ),
  (
    'Desafío Scout',
    'Campamento con caminata o exploración',
    'Programar y participar con su Patrulla en un campamento Scout que tenga una de estas características: duración de tres días con una caminata; duración de tres días con una excursión; o duración de cuatro días y dos exploraciones.',
    'opcional', 11, 3, 2
  ),
  (
    'Desafío Scout',
    'Exploración de interés',
    'Programar y participar con su Patrulla en una exploración a un sitio de interés.',
    'opcional', 12, 3, 2
  ),
  (
    'Desafío Scout',
    'Feria o festival',
    'Organizar una feria o festival en un campamento Scout, en su iglesia o en su escuela.',
    'opcional', 13, 3, 2
  ),
  (
    'Desafío Scout',
    'Recaudación de fondos',
    'Programar y ejecutar una actividad en la cual recaude fondos para su Patrulla.',
    'opcional', 14, 3, 2
  ),
  (
    'Desafío Scout',
    'Excursión de 48 horas',
    'Realizar con otra persona una excursión de 48 horas donde queden demostradas sus capacidades físicas e intelectuales.',
    'opcional', 15, 3, 2
  ),
  (
    'Acción Social',
    'Plan de acción comunitario',
    'Investigar las necesidades de su comunidad y elaborar un plan de acción que ayude a resolver alguna de ellas; presentarlo y ejecutarlo junto a su Patrulla y/o un grupo de vecinos de su comunidad.',
    'opcional', 16, 4, 2
  ),
  (
    'Acción Social',
    'Proyecto ecológico',
    'Elaborar un proyecto ecológico que pueda realizar con su Patrulla y/o un grupo de vecinos, y llevarlo a cabo.',
    'opcional', 17, 4, 2
  ),
  (
    'Acción Social',
    'Organismos y leyes',
    'Investigar sobre los principales organismos que velan por el cumplimiento de las leyes en su Municipio o Parroquia (Alcaldía, Policías Municipales, Tránsito Terrestre, Consejo Municipal u otros). De acuerdo con los resultados, diseñar una actividad orientada a mejorar el cumplimiento de una ley específica y ejecutarla junto a su Patrulla y/o un grupo de vecinos.',
    'opcional', 18, 4, 2
  ),
  (
    'Acción Social',
    'Proyecto de largo alcance',
    'Intervenir en algún proyecto de largo alcance que implique trabajo desde el comienzo de la etapa, tal como Programa ACUDE, proyectos UNICEF, campañas de vacunación, campañas de prevención, etc.',
    'opcional', 19, 4, 2
  ),
  (
    'Acción Social',
    'Modelos políticos',
    'Investigar sobre los modelos políticos presentes en su comunidad, sus basamentos filosóficos y sus mecanismos de acción local.',
    'opcional', 20, 4, 2
  ),
  (
    'Acción Social',
    'Eventos de juventudes',
    'Participar en eventos o actividades de juventudes promovidos por otras instituciones.',
    'opcional', 21, 4, 2
  )
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  orden = excluded.orden,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

commit;
