-- Bitácora — Catálogo compartido de Clan
-- 3 áreas, 17 subáreas y 204 actividades. Es idempotente.

begin;

-- Cuotas por etapa
alter table public.etapas
  add column if not exists basicos_requeridos integer not null default 0;
alter table public.etapas
  add column if not exists opcionales_requeridos integer not null default 0;
alter table public.etapas
  add column if not exists personales_requeridos integer not null default 0;

alter table public.etapas
  drop constraint if exists etapas_basicos_requeridos_check;
alter table public.etapas
  add constraint etapas_basicos_requeridos_check check (basicos_requeridos >= 0);
alter table public.etapas
  drop constraint if exists etapas_opcionales_requeridos_check;
alter table public.etapas
  add constraint etapas_opcionales_requeridos_check check (opcionales_requeridos >= 0);
alter table public.etapas
  drop constraint if exists etapas_personales_requeridos_check;
alter table public.etapas
  add constraint etapas_personales_requeridos_check check (personales_requeridos >= 0);

create table if not exists public.clan_actividades (
  id uuid primary key default gen_random_uuid(),
  area text not null check (length(btrim(area)) > 0),
  area_orden integer not null check (area_orden > 0),
  subarea text not null check (length(btrim(subarea)) > 0),
  subarea_orden integer not null check (subarea_orden > 0),
  nombre text not null check (length(btrim(nombre)) > 0),
  descripcion text not null check (length(btrim(descripcion)) > 0),
  tipo public.tipo_prueba not null,
  orden integer not null check (orden > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint clan_actividades_orden_unique unique (orden)
);

create index if not exists clan_actividades_area_idx
  on public.clan_actividades (area_orden, subarea_orden, orden);

-- Etapas de Clan
insert into public.etapas (
  rama, codigo, nombre, descripcion, orden, es_maxima_insignia,
  insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos
) values (
  'clan',
  'clan_precursor',
  'Precursor(a)',
  'Etapa de ingreso y compromiso inicial. Duración: 4 a 6 semanas.',
  1,
  false,
  null,
  2,
  2,
  0
)
on conflict (rama, codigo) do update set
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  orden = excluded.orden,
  es_maxima_insignia = excluded.es_maxima_insignia,
  basicos_requeridos = excluded.basicos_requeridos,
  opcionales_requeridos = excluded.opcionales_requeridos,
  personales_requeridos = excluded.personales_requeridos;

insert into public.etapas (
  rama, codigo, nombre, descripcion, orden, es_maxima_insignia,
  insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos
) values (
  'clan',
  'clan_expedicionario',
  'Expedicionario(a)',
  'Etapa de expedición y proyección comunitaria. Duración: 14 meses.',
  2,
  false,
  null,
  12,
  9,
  0
)
on conflict (rama, codigo) do update set
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  orden = excluded.orden,
  es_maxima_insignia = excluded.es_maxima_insignia,
  basicos_requeridos = excluded.basicos_requeridos,
  opcionales_requeridos = excluded.opcionales_requeridos,
  personales_requeridos = excluded.personales_requeridos;

insert into public.etapas (
  rama, codigo, nombre, descripcion, orden, es_maxima_insignia,
  insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos
) values (
  'clan',
  'clan_descubridor',
  'Descubridor(a)',
  'Etapa de descubrimiento y perseverancia. Duración: 14 meses.',
  3,
  false,
  null,
  9,
  6,
  0
)
on conflict (rama, codigo) do update set
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  orden = excluded.orden,
  es_maxima_insignia = excluded.es_maxima_insignia,
  basicos_requeridos = excluded.basicos_requeridos,
  opcionales_requeridos = excluded.opcionales_requeridos,
  personales_requeridos = excluded.personales_requeridos;

insert into public.etapas (
  rama, codigo, nombre, descripcion, orden, es_maxima_insignia,
  insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos
) values (
  'clan',
  'clan_fundador',
  'Fundador(a)',
  'Etapa de creación y elección de ruta. Duración: 14 meses.',
  4,
  false,
  null,
  6,
  9,
  3
)
on conflict (rama, codigo) do update set
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  orden = excluded.orden,
  es_maxima_insignia = excluded.es_maxima_insignia,
  basicos_requeridos = excluded.basicos_requeridos,
  opcionales_requeridos = excluded.opcionales_requeridos,
  personales_requeridos = excluded.personales_requeridos;

insert into public.etapas (
  rama, codigo, nombre, descripcion, orden, es_maxima_insignia,
  insignia_asset, basicos_requeridos, opcionales_requeridos, personales_requeridos
) values (
  'clan',
  'clan_rover_ciudadano',
  'Rover Ciudadano',
  'Máxima insignia del Clan. Duración: 6 a 8 meses.',
  5,
  true,
  null,
  0,
  9,
  3
)
on conflict (rama, codigo) do update set
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  orden = excluded.orden,
  es_maxima_insignia = excluded.es_maxima_insignia,
  basicos_requeridos = excluded.basicos_requeridos,
  opcionales_requeridos = excluded.opcionales_requeridos,
  personales_requeridos = excluded.personales_requeridos;

-- Actividades compartidas
insert into public.clan_actividades (
  area, area_orden, subarea, subarea_orden, nombre, descripcion, tipo, orden
) values
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Participa en las ceremonias de su religión.', 'Participa en las ceremonias de su religión.', 'basico', 1),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Participa en actividades o grupos juveniles de su religión.', 'Participa en actividades o grupos juveniles de su religión.', 'basico', 2),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Aplica los preceptos de la fe que profesa en su vida personal.', 'Aplica los preceptos de la fe que profesa en su vida personal.', 'basico', 3),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Mantiene contacto permanente con su guía espiritual.', 'Mantiene contacto permanente con su guía espiritual.', 'basico', 4),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Planifica un proyecto de servicio a su religión.', 'Planifica un proyecto de servicio a su religión.', 'basico', 5),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Participa en dos', 'Participa en dos (2) campañas humanitarias.', 'basico', 6),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Actúa como evangelizador.', 'Actúa como evangelizador.', 'opcional', 7),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Conoce dogmas de otras religiones.', 'Conoce dogmas de otras religiones.', 'opcional', 8),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Participa en servicios a su religión.', 'Participa en servicios a su religión.', 'opcional', 9),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Planifica y ejecuta actividades de introspección con jóvenes de su…', 'Planifica y ejecuta actividades de introspección con jóvenes de su religión.', 'opcional', 10),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Se interesa por las congregaciones religiosas de su religión.', 'Se interesa por las congregaciones religiosas de su religión.', 'opcional', 11),
  ('Servicio Social y Comunidad', 1, 'Religión', 1, 'Fomenta paseos con niños de su misma religión.', 'Fomenta paseos con niños de su misma religión.', 'opcional', 12),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Asume sus obligaciones en el hogar, por negociación con sus padres.', 'Asume sus obligaciones en el hogar, por negociación con sus padres.', 'basico', 13),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Dirige un proyecto en su hogar', 'Dirige un proyecto en su hogar (pintura, reparaciones eléctricas, etc.).', 'basico', 14),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Promueve las actividades de convivencia familiar.', 'Promueve las actividades de convivencia familiar.', 'basico', 15),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Mantiene la armonía en su núcleo familiar.', 'Mantiene la armonía en su núcleo familiar.', 'basico', 16),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Organiza un paseo con su núcleo familiar.', 'Organiza un paseo con su núcleo familiar.', 'basico', 17),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Realiza una actividad con su familia donde cada uno elabore un…', 'Realiza una actividad con su familia donde cada uno elabore un plato diferente.', 'basico', 18),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Participa en convivencias familiares organizadas por jóvenes.', 'Participa en convivencias familiares organizadas por jóvenes.', 'opcional', 19),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Induce a los miembros de su núcleo familiar a tomar cursos de…', 'Induce a los miembros de su núcleo familiar a tomar cursos de Autoestima y Relaciones Humanas.', 'opcional', 20),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Ayuda a orientar a un familiar o amigo cercano con problemas de…', 'Ayuda a orientar a un familiar o amigo cercano con problemas de conducta.', 'opcional', 21),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Realiza una actividad con su unidad donde se destaquen los valores…', 'Realiza una actividad con su unidad donde se destaquen los valores propios de la familia.', 'opcional', 22),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Organiza una actividad', 'Organiza una actividad (fiesta, reunión, etc.) en la cual participe su familia cercana.', 'opcional', 23),
  ('Servicio Social y Comunidad', 1, 'Familia', 2, 'Induce a los miembros de su familia a que participen en…', 'Induce a los miembros de su familia a que participen en actividades de su Grupo Scout.', 'opcional', 24),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Interviene en alguna actividad de su colectividad', 'Interviene en alguna actividad de su colectividad (periódico, cartelera, Junta de Condominio).', 'basico', 25),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Participa en actividades para mejorar su comunidad.', 'Participa en actividades para mejorar su comunidad.', 'basico', 26),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Promueve la creación de un centro juvenil dentro de su comunidad.', 'Promueve la creación de un centro juvenil dentro de su comunidad.', 'basico', 27),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Participa en campeonatos desarrollados dentro de su comunidad.', 'Participa en campeonatos desarrollados dentro de su comunidad.', 'basico', 28),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Induce a los jóvenes de su comunidad a tomar cursos de…', 'Induce a los jóvenes de su comunidad a tomar cursos de mejoramiento personal.', 'basico', 29),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Planifica con los miembros de su comunidad un servicio para…', 'Planifica con los miembros de su comunidad un servicio para mejorar algún sector de la misma.', 'basico', 30),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Ejecuta un servicio específico para mejorar el aspecto de un…', 'Ejecuta un servicio específico para mejorar el aspecto de un sector de su comunidad.', 'opcional', 31),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Defiende el desarrollo sustentable de la naturaleza', 'Defiende el desarrollo sustentable de la naturaleza; arboriza.', 'opcional', 32),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Defiende las áreas comunes de su comunidad.', 'Defiende las áreas comunes de su comunidad.', 'opcional', 33),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Participa con miembros de su comunidad en una campaña de vacunación.', 'Participa con miembros de su comunidad en una campaña de vacunación.', 'opcional', 34),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Crea una campaña de concienciación en su comunidad para mejorar la…', 'Crea una campaña de concienciación en su comunidad para mejorar la calidad de vida.', 'opcional', 35),
  ('Servicio Social y Comunidad', 1, 'Comunidad', 3, 'Realiza un evento en su comunidad e invita a las autoridades…', 'Realiza un evento en su comunidad e invita a las autoridades civiles de la parroquia para darlas a conocer.', 'opcional', 36),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Mejora su rendimiento académico en un punto.', 'Mejora su rendimiento académico en un punto.', 'basico', 37),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Aumenta la productividad en su trabajo en un 5 %.', 'Aumenta la productividad en su trabajo en un 5 %.', 'basico', 38),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Sirve de facilitador a un compañero de estudios que tenga…', 'Sirve de facilitador a un compañero de estudios que tenga dificultades para entender alguna materia que él domine.', 'basico', 39),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Crea un club de estudios.', 'Crea un club de estudios.', 'basico', 40),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Propone una mejora en su sistema de trabajo.', 'Propone una mejora en su sistema de trabajo.', 'basico', 41),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Aprende las reglas de seguridad industrial en su trabajo.', 'Aprende las reglas de seguridad industrial en su trabajo.', 'basico', 42),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Toma una materia o curso de verano.', 'Toma una materia o curso de verano.', 'opcional', 43),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Promueve cursos o convivencias de crecimiento personal.', 'Promueve cursos o convivencias de crecimiento personal.', 'opcional', 44),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Organiza foros, seminarios o charlas sobre temas importantes para…', 'Organiza foros, seminarios o charlas sobre temas importantes para su comunidad estudiantil o en el sitio donde trabaja.', 'opcional', 45),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Promueve y participa en la identificación de la empresa donde trabaja.', 'Promueve y participa en la identificación de la empresa donde trabaja.', 'opcional', 46),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Organiza campeonatos deportivos o culturales en la comunidad…', 'Organiza campeonatos deportivos o culturales en la comunidad estudiantil o en el lugar de trabajo.', 'opcional', 47),
  ('Servicio Social y Comunidad', 1, 'Escuela o Trabajo', 4, 'Organiza cooperativas para formar una biblioteca o mejora la…', 'Organiza cooperativas para formar una biblioteca o mejora la existente en su lugar de estudio.', 'opcional', 48),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Se integra a la Comunidad Bolivariana de su liceo o universidad.', 'Se integra a la Comunidad Bolivariana de su liceo o universidad.', 'basico', 49),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Realiza investigaciones sobre sus raíces históricas.', 'Realiza investigaciones sobre sus raíces históricas.', 'basico', 50),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Busca información sobre los cambios de los procesos en el país y…', 'Busca información sobre los cambios de los procesos en el país y los representa.', 'basico', 51),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Conoce una zona histórica de su región y verbaliza su significado.', 'Conoce una zona histórica de su región y verbaliza su significado.', 'basico', 52),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Enumera sus deberes y derechos de ciudadano.', 'Enumera sus deberes y derechos de ciudadano.', 'basico', 53),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Demuestra el conocimiento sobre las ceremonias a los símbolos patrios.', 'Demuestra el conocimiento sobre las ceremonias a los símbolos patrios.', 'basico', 54),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Participa en cursos, seminarios o eventos que refuerzan la…', 'Participa en cursos, seminarios o eventos que refuerzan la venezolanidad.', 'opcional', 55),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Se prepara para actuar como guía histórico en su región.', 'Se prepara para actuar como guía histórico en su región.', 'opcional', 56),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Asume la defensa de sus derechos y obligaciones.', 'Asume la defensa de sus derechos y obligaciones.', 'opcional', 57),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Participa en las elecciones nacionales o regionales ejerciendo su…', 'Participa en las elecciones nacionales o regionales ejerciendo su derecho al voto.', 'opcional', 58),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Participa en campañas en pro de la Identidad Nacional presentando…', 'Participa en campañas en pro de la Identidad Nacional presentando su nombre a la colectividad.', 'opcional', 59),
  ('Servicio Social y Comunidad', 1, 'Identidad Nacional', 5, 'Elabora y ejecuta con los miembros de su unidad un proyecto de…', 'Elabora y ejecuta con los miembros de su unidad un proyecto de servicio a una comunidad indígena.', 'opcional', 60),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Sabe ejecutar las técnicas básicas de Campismo.', 'Sabe ejecutar las técnicas básicas de Campismo.', 'basico', 61),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Participa activamente en un curso de Vivencia al Aire Libre.', 'Participa activamente en un curso de Vivencia al Aire Libre.', 'basico', 62),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Toma un curso básico de rescate y salvamento.', 'Toma un curso básico de rescate y salvamento.', 'basico', 63),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Adquiere las técnicas básicas de Primeros Auxilios.', 'Adquiere las técnicas básicas de Primeros Auxilios.', 'basico', 64),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Sirve de sinodal de campismo a las unidades intermedias.', 'Sirve de sinodal de campismo a las unidades intermedias.', 'basico', 65),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Sirve de sinodal a las unidades menores en Primeros Auxilios.', 'Sirve de sinodal a las unidades menores en Primeros Auxilios.', 'basico', 66),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Participa en un curso de supervivencia', 'Participa en un curso de supervivencia (Campismo Avanzado).', 'opcional', 67),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Demuestra a su unidad lo aprendido en un curso de campismo.', 'Demuestra a su unidad lo aprendido en un curso de campismo.', 'opcional', 68),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Se especializa en un curso de Rescate y Salvamento.', 'Se especializa en un curso de Rescate y Salvamento.', 'opcional', 69),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Demuestra a su unidad lo aprendido en Primeros Auxilios.', 'Demuestra a su unidad lo aprendido en Primeros Auxilios.', 'opcional', 70),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Prepara y dicta charlas de Primeros Auxilios a las unidades…', 'Prepara y dicta charlas de Primeros Auxilios a las unidades intermedias.', 'opcional', 71),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Campismo', 1, 'Prepara y dicta charlas de Rescate y Salvamento a las unidades…', 'Prepara y dicta charlas de Rescate y Salvamento a las unidades intermedias.', 'opcional', 72),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Sabe ejecutar limpiamente los nudos', 'Sabe ejecutar limpiamente los nudos: Rizo plano, As de Guía, Margarita y Vuelta de Escota.', 'basico', 73),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Elabora limpiamente todas las construcciones de un campamento.', 'Elabora limpiamente todas las construcciones de un campamento.', 'basico', 74),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Ejecuta perfectamente tres', 'Ejecuta perfectamente tres (3) amarres y diez (10) nudos.', 'basico', 75),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Sabe armar un refugio con elementos naturales y organiza…', 'Sabe armar un refugio con elementos naturales y organiza perfectamente su morral.', 'basico', 76),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Demuestra el uso correcto de las herramientas en un campamento.', 'Demuestra el uso correcto de las herramientas en un campamento.', 'basico', 77),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Enseña a un joven de su unidad por lo menos diez', 'Enseña a un joven de su unidad por lo menos diez (10) nudos y tres (3) amarres.', 'basico', 78),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Actúa como instructor en un campamento de ramas menores en la…', 'Actúa como instructor en un campamento de ramas menores en la construcción de una torre de observación (4 m).', 'opcional', 79),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Elabora una exposición en su grupo con maquetas a escala de un…', 'Elabora una exposición en su grupo con maquetas a escala de un campamento.', 'opcional', 80),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Elabora en un campamento una construcción de Pionerismo Francés.', 'Elabora en un campamento una construcción de Pionerismo Francés.', 'opcional', 81),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Toma un curso de cocina primitiva.', 'Toma un curso de cocina primitiva.', 'opcional', 82),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Elabora en un campamento por lo menos tres', 'Elabora en un campamento por lo menos tres (3) comidas sin utensilios convencionales.', 'opcional', 83),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Pionerismo', 2, 'Asume el cargo de intendente de la unidad por lo menos seis', 'Asume el cargo de intendente de la unidad por lo menos seis (6) meses.', 'opcional', 84),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Toma un curso de especialización en el área que más le atraiga.', 'Toma un curso de especialización en el área que más le atraiga.', 'basico', 85),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Participa activamente en un Seminario de Actividades Rover.', 'Participa activamente en un Seminario de Actividades Rover.', 'basico', 86),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Toma un curso acerca de nuevas tecnologías.', 'Toma un curso acerca de nuevas tecnologías.', 'basico', 87),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Se reúne con profesionales de distintas áreas para definir su real…', 'Se reúne con profesionales de distintas áreas para definir su real vocación.', 'basico', 88),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Planifica, organiza y ejecuta por lo menos dos actividades de las…', 'Planifica, organiza y ejecuta por lo menos dos actividades de las propuestas como Actividades Rover.', 'basico', 89),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Demuestra ante su unidad el alcance de las nuevas tecnologías.', 'Demuestra ante su unidad el alcance de las nuevas tecnologías.', 'basico', 90),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Demuestra a los miembros de su unidad lo aprendido en su especialidad.', 'Demuestra a los miembros de su unidad lo aprendido en su especialidad.', 'opcional', 91),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Se especializa en una de las áreas de comunicación.', 'Se especializa en una de las áreas de comunicación.', 'opcional', 92),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Toma parte activa en la planificación de un evento regional.', 'Toma parte activa en la planificación de un evento regional.', 'opcional', 93),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Crea un tipo de comunicación y lo enseña a los miembros de su unidad.', 'Crea un tipo de comunicación y lo enseña a los miembros de su unidad.', 'opcional', 94),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Planifica y ejecuta una actividad del Jamboree del Aire donde…', 'Planifica y ejecuta una actividad del Jamboree del Aire donde participen por lo menos 30 miembros de su grupo.', 'opcional', 95),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Especialidades (Actividades)', 3, 'Se especializa en la planificación y ejecución de actividades…', 'Se especializa en la planificación y ejecución de actividades multitudinarias de su rama.', 'opcional', 96),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Participa en dos excursiones de su unidad a sitios no explorados.', 'Participa en dos excursiones de su unidad a sitios no explorados.', 'basico', 97),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Sabe orientarse en un sitio despoblado por medios no convencionales.', 'Sabe orientarse en un sitio despoblado por medios no convencionales.', 'basico', 98),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Conoce el uso correcto de la Rosa de los Vientos.', 'Conoce el uso correcto de la Rosa de los Vientos.', 'basico', 99),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Ayuda a diseñar la caminata de un joven de su unidad y lo acompaña…', 'Ayuda a diseñar la caminata de un joven de su unidad y lo acompaña en la misma.', 'basico', 100),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Diseña y realiza una excursión por una zona inexplorada y la lleva…', 'Diseña y realiza una excursión por una zona inexplorada y la lleva a cabo con su unidad.', 'basico', 101),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Toma un curso de montañismo o similar.', 'Toma un curso de montañismo o similar.', 'basico', 102),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Visita dos poblaciones desconocidas para él y se vincula con sus…', 'Visita dos poblaciones desconocidas para él y se vincula con sus habitantes.', 'opcional', 103),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Se ofrece como voluntario para ayudar a un miembro de la rama…', 'Se ofrece como voluntario para ayudar a un miembro de la rama intermedia en actividades de exploración.', 'opcional', 104),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Conoce perfectamente por lo menos tres formas de comunicación no…', 'Conoce perfectamente por lo menos tres formas de comunicación no convencionales.', 'opcional', 105),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Busca sitios adecuados para futuros campamentos de su grupo o unidad.', 'Busca sitios adecuados para futuros campamentos de su grupo o unidad.', 'opcional', 106),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Participa activamente en un grupo excursionista de su comunidad.', 'Participa activamente en un grupo excursionista de su comunidad.', 'opcional', 107),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Exploración', 4, 'Promueve por lo menos dos actividades de exploración con otros Clanes.', 'Promueve por lo menos dos actividades de exploración con otros Clanes.', 'opcional', 108),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Participa en discusiones de Ley y Promesa Scout y expone sus…', 'Participa en discusiones de Ley y Promesa Scout y expone sus pareceres ante los miembros de su unidad.', 'basico', 109),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Participa en las discusiones del libro *Roverismo Hacia el Éxito*.', 'Participa en las discusiones del libro *Roverismo Hacia el Éxito*.', 'basico', 110),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Sirve como sinodal en las unidades menores.', 'Sirve como sinodal en las unidades menores.', 'basico', 111),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Asiste regularmente a las actividades de su grupo.', 'Asiste regularmente a las actividades de su grupo.', 'basico', 112),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Asume un cargo dentro del Consejo de su unidad por un mínimo de un…', 'Asume un cargo dentro del Consejo de su unidad por un mínimo de un año.', 'basico', 113),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Interviene en la planificación de las actividades de su unidad.', 'Interviene en la planificación de las actividades de su unidad.', 'basico', 114),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Sirve de tutor por lo menos a dos', 'Sirve de tutor por lo menos a dos (2) jóvenes que se inicien en la rama.', 'opcional', 115),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Escoge un libro no Scout o una película sobre crecimiento personal…', 'Escoge un libro no Scout o una película sobre crecimiento personal y lo discute en su unidad.', 'opcional', 116),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Se prepara adecuadamente para prestar un servicio a su grupo.', 'Se prepara adecuadamente para prestar un servicio a su grupo.', 'opcional', 117),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Participa activamente en un curso de Autoestima.', 'Participa activamente en un curso de Autoestima.', 'opcional', 118),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Forma parte del equipo de servicio en un curso de Autoestima.', 'Forma parte del equipo de servicio en un curso de Autoestima.', 'opcional', 119),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Ley y Promesa', 5, 'Respeta y acata las normas de su grupo y de su unidad.', 'Respeta y acata las normas de su grupo y de su unidad.', 'opcional', 120),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Participa en campañas de arborización en el lugar donde estudia o…', 'Participa en campañas de arborización en el lugar donde estudia o en el local de reunión.', 'basico', 121),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Promueve en su unidad la participación en cursos de conservación.', 'Promueve en su unidad la participación en cursos de conservación.', 'basico', 122),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Se responsabiliza en un proyecto para la mejora de un ambiente…', 'Se responsabiliza en un proyecto para la mejora de un ambiente natural deteriorado.', 'basico', 123),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Identifica los recursos con los cuales cuenta para la mejora del…', 'Identifica los recursos con los cuales cuenta para la mejora del medio ambiente que lo rodea y les saca el mejor provecho posible.', 'basico', 124),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Diseña y elabora un mural o grafiti alegórico al Conservacionismo…', 'Diseña y elabora un mural o grafiti alegórico al Conservacionismo en su local o comunidad.', 'basico', 125),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Hace un estudio sobre los materiales reciclables del sector que…', 'Hace un estudio sobre los materiales reciclables del sector que habita.', 'basico', 126),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Toma un curso de prevención de incendios forestales.', 'Toma un curso de prevención de incendios forestales.', 'opcional', 127),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Involucra a la comunidad y a su unidad en un proyecto ecológico…', 'Involucra a la comunidad y a su unidad en un proyecto ecológico creado por él y lo lleva a cabo.', 'opcional', 128),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Prepara y dicta una charla sobre prevención de incendios…', 'Prepara y dicta una charla sobre prevención de incendios forestales a las unidades menores.', 'opcional', 129),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Efectúa un estudio sobre la flora y fauna de Venezuela y dicta una…', 'Efectúa un estudio sobre la flora y fauna de Venezuela y dicta una charla sobre el tema a su unidad.', 'opcional', 130),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Diseña una campaña de reciclaje y la lleva a cabo con su unidad.', 'Diseña una campaña de reciclaje y la lleva a cabo con su unidad.', 'opcional', 131),
  ('Vivencia al Aire Libre (Actividades Scouts)', 2, 'Conservación', 6, 'Elabora un proyecto acerca de cómo preservar nuestras etnias y lo…', 'Elabora un proyecto acerca de cómo preservar nuestras etnias y lo lleva a cabo.', 'opcional', 132),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Realiza una actividad al aire libre con miembros de su unidad y…', 'Realiza una actividad al aire libre con miembros de su unidad y demuestra cómo utilizar el tiempo libre eficientemente.', 'basico', 133),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Promociona un campeonato deportivo donde participen algunos de los…', 'Promociona un campeonato deportivo donde participen algunos de los miembros de su unidad.', 'basico', 134),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Induce a los miembros de su unidad a mejorar su fortaleza física…', 'Induce a los miembros de su unidad a mejorar su fortaleza física mediante actividades corporales.', 'basico', 135),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Planifica y ejecuta cómo ejercitarse diariamente de una manera…', 'Planifica y ejecuta cómo ejercitarse diariamente de una manera eficiente.', 'basico', 136),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Participa en dos excursiones de su unidad donde se ponga de…', 'Participa en dos excursiones de su unidad donde se ponga de manifiesto su fortaleza física.', 'basico', 137),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Prepara y dicta una charla a los miembros de su unidad sobre cómo…', 'Prepara y dicta una charla a los miembros de su unidad sobre cómo mantenerse físicamente sano.', 'basico', 138),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Forma parte de un equipo físico/deportivo de su comunidad.', 'Forma parte de un equipo físico/deportivo de su comunidad.', 'opcional', 139),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Participa en un curso de supervivencia, rappel, escalada libre o…', 'Participa en un curso de supervivencia, rappel, escalada libre o uno de su elección.', 'opcional', 140),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Toma un curso de Rescate y Salvamento.', 'Toma un curso de Rescate y Salvamento.', 'opcional', 141),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Sirve como sinodal por lo menos en dos actividades corporales en…', 'Sirve como sinodal por lo menos en dos actividades corporales en las unidades menores.', 'opcional', 142),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Se preocupa por el bienestar físico de los miembros de su unidad…', 'Se preocupa por el bienestar físico de los miembros de su unidad creando actividades para ello.', 'opcional', 143),
  ('Desarrollo Personal', 3, 'Desarrollo Corporal', 1, 'Conoce su organismo, lo conserva armónicamente en buen estado y…', 'Conoce su organismo, lo conserva armónicamente en buen estado y desarrolla sus posibilidades físicas.', 'opcional', 144),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Promueve dos', 'Promueve dos (2) salidas con su unidad a museos, sitios históricos, parques o exposiciones.', 'basico', 145),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Realiza un foro o charla de una actividad cultural.', 'Realiza un foro o charla de una actividad cultural.', 'basico', 146),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Diseña y ejecuta con su unidad una representación teatral donde se…', 'Diseña y ejecuta con su unidad una representación teatral donde se destaquen los valores Scouts.', 'basico', 147),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Diseña y ejecuta un cine-foro en su grupo.', 'Diseña y ejecuta un cine-foro en su grupo.', 'basico', 148),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Participa activamente en un evento cultural de su comunidad.', 'Participa activamente en un evento cultural de su comunidad.', 'basico', 149),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Participa en por lo menos dos', 'Participa en por lo menos dos (2) cursos artesanales.', 'basico', 150),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Induce a los miembros de su unidad a participar en cursos de…', 'Induce a los miembros de su unidad a participar en cursos de artesanía.', 'opcional', 151),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Promueve una exposición artesanal en su grupo.', 'Promueve una exposición artesanal en su grupo.', 'opcional', 152),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Organiza un concierto en el grupo Scout e invita a las…', 'Organiza un concierto en el grupo Scout e invita a las organizaciones juveniles del sector.', 'opcional', 153),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Organiza una fogata donde se inviten otras organizaciones juveniles.', 'Organiza una fogata donde se inviten otras organizaciones juveniles.', 'opcional', 154),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Se preocupa por adquirir habilidad en una actividad artesanal.', 'Se preocupa por adquirir habilidad en una actividad artesanal.', 'opcional', 155),
  ('Desarrollo Personal', 3, 'Desarrollo Cultural', 2, 'Organiza y participa en una feria artesanal de su grupo.', 'Organiza y participa en una feria artesanal de su grupo.', 'opcional', 156),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Practica un oficio que mejore su calidad de vida.', 'Practica un oficio que mejore su calidad de vida.', 'basico', 157),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Describe el proceso productivo al cual se ha vinculado y demuestra…', 'Describe el proceso productivo al cual se ha vinculado y demuestra cómo le beneficia.', 'basico', 158),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Induce a otros jóvenes de su grupo o comunidad que estén…', 'Induce a otros jóvenes de su grupo o comunidad que estén desocupados a integrarse a una ocupación.', 'basico', 159),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Expone las normas de seguridad industrial del lugar donde trabaja…', 'Expone las normas de seguridad industrial del lugar donde trabaja y explica por qué existen.', 'basico', 160),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Investiga las posibilidades de mejorar su trabajo.', 'Investiga las posibilidades de mejorar su trabajo.', 'basico', 161),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Asume la responsabilidad de su propia formación como ciudadano.', 'Asume la responsabilidad de su propia formación como ciudadano.', 'basico', 162),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Ayuda a un compañero a conseguir empleo.', 'Ayuda a un compañero a conseguir empleo.', 'opcional', 163),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Toma un curso para mejorar su calidad de vida', 'Toma un curso para mejorar su calidad de vida (computación, electrónica, etc.).', 'opcional', 164),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Elabora metas para superar el puesto que ocupa actualmente en su…', 'Elabora metas para superar el puesto que ocupa actualmente en su trabajo.', 'opcional', 165),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Diseña un proyecto para superar su producción en el sitio de…', 'Diseña un proyecto para superar su producción en el sitio de trabajo o estudio.', 'opcional', 166),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Identifica algunos medios para adquirir habilidades y contacta a…', 'Identifica algunos medios para adquirir habilidades y contacta a quienes las proveen.', 'opcional', 167),
  ('Desarrollo Personal', 3, 'Desarrollo Ocupacional', 3, 'Demuestra sus capacidades personales para desempeñar cualquier…', 'Demuestra sus capacidades personales para desempeñar cualquier labor en forma responsable.', 'opcional', 168),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Mantiene su documentación personal vigente.', 'Mantiene su documentación personal vigente.', 'basico', 169),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Da a conocer su grupo en la comunidad al ofertarse a la hora de…', 'Da a conocer su grupo en la comunidad al ofertarse a la hora de una actividad comunal.', 'basico', 170),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Integra a los miembros del Clan en actividades con sus amigos no…', 'Integra a los miembros del Clan en actividades con sus amigos no Scouts.', 'basico', 171),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Conoce y practica las normas de buena conducta.', 'Conoce y practica las normas de buena conducta.', 'basico', 172),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Participa en tres Noches Rovers o en un evento Nacional de la Rama…', 'Participa en tres Noches Rovers o en un evento Nacional de la Rama Mayor.', 'basico', 173),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Participa en un servicio en los campamentos de unidades intermedias', 'Participa en un servicio en los campamentos de unidades intermedias: Jamboree, Carepas, Cadipas, etc.', 'basico', 174),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Realiza visitas a instituciones nacionales', 'Realiza visitas a instituciones nacionales (ministerios, Congreso, etc.) y comprende la importancia de las mismas.', 'opcional', 175),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Se integra a grupos de bienestar comunitario.', 'Se integra a grupos de bienestar comunitario.', 'opcional', 176),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Participa activamente en actividades del Distrito.', 'Participa activamente en actividades del Distrito.', 'opcional', 177),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Participa activamente por un mes en actividades de otro Clan.', 'Participa activamente por un mes en actividades de otro Clan.', 'opcional', 178),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Se vincula a proyectos para la integración de los países.', 'Se vincula a proyectos para la integración de los países.', 'opcional', 179),
  ('Desarrollo Personal', 3, 'Desarrollo Social', 4, 'Mantiene contacto regular con miembros de la Hermandad Scout…', 'Mantiene contacto regular con miembros de la Hermandad Scout Mundial más allá de sus fronteras.', 'opcional', 180),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Induce a los miembros de su grupo Scout a participar en servicios…', 'Induce a los miembros de su grupo Scout a participar en servicios en su iglesia.', 'basico', 181),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Participa en una charla sobre la mística y el Espíritu Scout.', 'Participa en una charla sobre la mística y el Espíritu Scout.', 'basico', 182),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Participa en convivencias y encuentros con otros Clanes.', 'Participa en convivencias y encuentros con otros Clanes.', 'basico', 183),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Realiza una actividad de reflexión personal identificando sus…', 'Realiza una actividad de reflexión personal identificando sus fortalezas y debilidades.', 'basico', 184),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Demuestra los principios de su fe y el cumplimiento de los mismos.', 'Demuestra los principios de su fe y el cumplimiento de los mismos.', 'basico', 185),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Planifica formas de superación personal y se traza metas para…', 'Planifica formas de superación personal y se traza metas para cumplirlas.', 'basico', 186),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Ayuda a sus amigos a superar problemas.', 'Ayuda a sus amigos a superar problemas.', 'opcional', 187),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Realiza un servicio a la comunidad tomando en cuenta la proyección…', 'Realiza un servicio a la comunidad tomando en cuenta la proyección práctica y espiritual de los escollos.', 'opcional', 188),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Prepara espiritualmente a un hermano Scout que esté entrando a la…', 'Prepara espiritualmente a un hermano Scout que esté entrando a la rama mayor.', 'opcional', 189),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Escoge un grupo afín a sus intereses para lograr un mejor…', 'Escoge un grupo afín a sus intereses para lograr un mejor crecimiento espiritual.', 'opcional', 190),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Participa activamente en un retiro espiritual de su dogma de fe.', 'Participa activamente en un retiro espiritual de su dogma de fe.', 'opcional', 191),
  ('Desarrollo Personal', 3, 'Desarrollo Espiritual', 5, 'Participa activamente en por lo menos dos servicios espirituales…', 'Participa activamente en por lo menos dos servicios espirituales de otra comunidad.', 'opcional', 192),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Dirige una mesa redonda o un foro donde se trate un tema de…', 'Dirige una mesa redonda o un foro donde se trate un tema de interés común.', 'basico', 193),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Participa activamente en la programación de las actividades de su…', 'Participa activamente en la programación de las actividades de su unidad.', 'basico', 194),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Participa en un curso de Toma de Decisiones.', 'Participa en un curso de Toma de Decisiones.', 'basico', 195),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Organiza y dirige por lo menos 3 Noches Rover.', 'Organiza y dirige por lo menos 3 Noches Rover.', 'basico', 196),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Dirige una actividad de comunicación', 'Dirige una actividad de comunicación (vídeo, mural, periódico, etc.).', 'basico', 197),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Realiza un curso de Planificación y Programación.', 'Realiza un curso de Planificación y Programación.', 'basico', 198),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Organiza un foro con personas especializadas en un tema.', 'Organiza un foro con personas especializadas en un tema.', 'opcional', 199),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Propone actividades donde se manifieste su liderazgo.', 'Propone actividades donde se manifieste su liderazgo.', 'opcional', 200),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Participa en la programación de actividades de las unidades menores.', 'Participa en la programación de actividades de las unidades menores.', 'opcional', 201),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Dirige una actividad artística', 'Dirige una actividad artística (teatro, canto, títeres).', 'opcional', 202),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Interviene en la planificación, dirección y desarrollo de un…', 'Interviene en la planificación, dirección y desarrollo de un servicio a su comunidad o escuela.', 'opcional', 203),
  ('Desarrollo Personal', 3, 'Liderazgo', 6, 'Toma un curso de computación o de idiomas.', 'Toma un curso de computación o de idiomas.', 'opcional', 204)
on conflict (orden) do update set
  area = excluded.area,
  area_orden = excluded.area_orden,
  subarea = excluded.subarea,
  subarea_orden = excluded.subarea_orden,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo;

-- RLS
alter table public.clan_actividades enable row level security;

drop policy if exists "clan_actividades_select_catalog" on public.clan_actividades;
create policy "clan_actividades_select_catalog"
on public.clan_actividades for select
to authenticated
using (
  public.is_admin()
  or public.current_rama() in ('manada', 'tropa', 'clan')
);

drop policy if exists "clan_actividades_admin_write" on public.clan_actividades;
create policy "clan_actividades_admin_write"
on public.clan_actividades for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

grant select, insert, update, delete on public.clan_actividades to authenticated;
revoke all on public.clan_actividades from anon;

drop trigger if exists clan_actividades_set_updated_at on public.clan_actividades;
create trigger clan_actividades_set_updated_at
before update on public.clan_actividades
for each row execute function public.set_updated_at();

comment on table public.clan_actividades is
  'Catálogo compartido de actividades del Clan. Cada etapa define cuotas.';

commit;
