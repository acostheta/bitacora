-- Bitácora — Catálogo único de indicadores por unidad
-- Los indicadores ya no pertenecen a una etapa. Cada joven los asigna
-- a una etapa usando logros_joven.etapa_id.

begin;

-- Reinicio solicitado: se borran los logros de indicadores existentes.
delete from public.logros_joven;
delete from public.indicadores_logro;

-- El catálogo deja de estar atado a una etapa.
drop trigger if exists indicadores_logro_validar on public.indicadores_logro;
drop function if exists public.validar_indicador_logro();
alter table public.indicadores_logro
  drop constraint if exists indicadores_logro_etapa_orden_unique;
drop index if exists indicadores_logro_rama_etapa_idx;
alter table public.indicadores_logro drop column if exists etapa_id;
alter table public.indicadores_logro
  add constraint indicadores_logro_rama_area_orden_unique unique (rama, area, orden);
create index if not exists indicadores_logro_rama_area_orden_idx
  on public.indicadores_logro (rama, area_orden, orden);

-- Metas de indicadores por etapa de la app.
alter table public.etapas
  add column if not exists indicadores_requeridos integer not null default 0
  check (indicadores_requeridos >= 0);

update public.etapas set indicadores_requeridos = case codigo
  when 'manada_lobato' then 31
  when 'manada_huella_fresca' then 30
  when 'manada_huella_alerta' then 31
  when 'manada_huella_agil' then 30
  when 'manada_huella_libre' then 31
  when 'manada_lobo_saltarin' then 30
  when 'tropa_aventurero' then 49
  when 'tropa_explorador' then 49
  when 'tropa_pionero' then 49
  when 'tropa_scout_bolivar' then 49
  when 'comunidad_peregrino' then 26
  when 'comunidad_precursor' then 26
  when 'comunidad_viajero' then 26
  when 'comunidad_caminante_visionario' then 25
  when 'clan_precursor' then 8
  when 'clan_expedicionario' then 7
  when 'clan_descubridor' then 8
  when 'clan_fundador' then 8
  when 'clan_rover_ciudadano' then 8
  else indicadores_requeridos end
where codigo in ('manada_lobato', 'manada_huella_fresca', 'manada_huella_alerta', 'manada_huella_agil', 'manada_huella_libre', 'manada_lobo_saltarin', 'tropa_aventurero', 'tropa_explorador', 'tropa_pionero', 'tropa_scout_bolivar', 'comunidad_peregrino', 'comunidad_precursor', 'comunidad_viajero', 'comunidad_caminante_visionario', 'clan_precursor', 'clan_expedicionario', 'clan_descubridor', 'clan_fundador', 'clan_rover_ciudadano');

-- Cada logro del joven queda asignado a una etapa.
alter table public.logros_joven
  add column if not exists etapa_id uuid references public.etapas (id) on delete cascade;
alter table public.logros_joven alter column etapa_id set not null;
create index if not exists logros_joven_joven_etapa_idx
  on public.logros_joven (joven_id, etapa_id);

-- Nuevo catálogo único por unidad y área.
insert into public.indicadores_logro (rama, area, area_orden, orden, descripcion) values
  ('manada'::public.rama_scout, 'Corporalidad', 1, 1, 'Cumple las tareas en la oportunidad en que se le pide.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 2, 'Define para cual fecha desea tener una insignia y trabaja para obtenerla.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 3, 'Usa la lectura como mecanismo para el descanso.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 4, 'Describe las diferencias que observa entre su organismo y el de otros.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 5, 'Pide a familiares y adultos Scouts la ayuda que requiere para adquirir habilidades y las practica.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 6, 'Mantiene en su casa la clasificación de ciertos desperdicios sólidos.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 7, 'Se da cuenta de los cambios en su organismo cuando hace un esfuerzo.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 8, 'Elabora un horario para sus actividades diarias en época de estudios.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 9, 'Disfruta las actividades de agilidad tanto física como mental.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 10, 'Elabora objetos utilitarios escogidos libremente.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 11, 'Se esfuerza por aprender habilidades que requiere en excursiones y acantonamientos.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 12, 'Identifica elementos propios del lugar donde realiza las excursiones.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 13, 'Identifica las destrezas que ha adquirido.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 14, 'Disfruta de sus actividades.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 15, 'Desarrolla acciones de higiene personal sin que se le solicite.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 16, 'Cumple con una rutina de limpieza, después de jugar.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 17, 'Asume la limpieza y el orden de áreas comunes en su casa.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 18, 'Elabora y lleva a cabo un cronograma de trabajo ante una tarea a ejecutar'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 19, 'Se asegura de mantener en buenas condiciones el lugar donde ha realizado actividades.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 20, 'Interviene en definir qué hacer y cuando hacerlo, para que junto a otros Lobatos y Lobeznas aprenda, estudie y ayude en su casa.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 21, 'Utiliza diversas formas para lograr el descanso con la aprobación familiar.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 22, 'Utiliza sus cinco sentidos en su relación con su familia y escuela, pudiendo describirlos con propiedad.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 23, 'Cumple las actividades que se le asignan, en el tiempo señalado, con la ayuda de otros'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 24, 'Participa espontáneamente en actividades que requieren utilizar sus capacidades y explica lo hecho y el aporte que ha dado.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 25, 'Participa en actividades que le enseñen a mejorar la calidad de vida.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 26, 'Practica actividades individuales y en grupo, de carácter físico y mental.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 27, 'Integra su creatividad mental y su destreza física para provecho de su entorno.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 28, 'Se integra a actividades familiares, escolares, Scouts, efectuadas en un ambiente natural y ayuda a los demás a tener mejor experiencia.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 29, 'Aprende y disfruta de su relación con el medio natural, sin destruirlo.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 30, 'Describe cabalmente diferentes partes de su cuerpo y como ellas le permiten disfrutar la vida.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 31, 'Utiliza su cuerpo y su mente, de forma que se siente satisfecho consigo mismo.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 32, 'Cumple diariamente con acciones para mantenerse limpio.'),
  ('manada'::public.rama_scout, 'Corporalidad', 1, 33, 'Mantiene limpio y en orden su espacio físico, según lo solicitado por sus padres, maestros y comunidad.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 1, 'Elabora junto a los otros, el cronograma de trabajo del Consejo de Patrulla y vigila su cumplimiento.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 2, 'Programa junto a sus padres el uso de su tiempo libre.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 3, 'Utiliza la conversación con otros como medio para descansar.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 4, 'Determina la alimentación que requiere según su edad y actividad.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 5, 'Elabora su horario de actividades, dando especial atención a las que contribuyen a su desarrollo'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 6, 'Explica los cambios orgánicos que observa en quienes son mayores que él o ella.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 7, 'Identifica los cambios que suceden en su organismo producto de su desarrollo, y las diferencias con los de otro sexo'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 8, 'Invierte por lo menos 8 horas de sueño para descansar.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 9, 'Realiza actividades fuertes sin excederse'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 10, 'Se vincula a grupos para realizar las actividades de su interés.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 11, 'Cumple un horario de estudios que le permite cumplir con lo que se le pide.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 12, 'Se prepara en la ciudad para los eventos al aire libre.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 13, 'Enseña a otros sus habilidades para vivir al aire libre'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 14, 'Mantiene orden y limpieza en el campamento.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 15, 'Se plantea cómo quiere ser y actúa para lograrlo.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 16, 'Participa junto a sus mayores en la elaboración de la lista de alimentos y en la compra de los mismos.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 17, 'Describe lo que quiere lograr en la vida y cómo lo está logrando.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 18, 'Periódicamente, limpia a profundidad su cuarto y otras áreas de su casa.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 19, 'Incluye en sus actividades diarias la limpieza y el orden de sus objetos.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 20, 'Participa en actividades de la Unidad para restituir el orden y la limpieza de los locales que utiliza.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 21, 'Ejecuta un programa de sus actividades de una semana, para cumplir con los diferentes roles que ejerce (familia, Scouts, estudios/ trabajo).'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 22, 'Participa activamente en la decisión de cómo invertir su tiempo.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 23, 'Compagina las formas de descanso que le gustan con las obligaciones que le son propias.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 24, 'Razona cuales actividades son perjudiciales para su desarrollo social.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 25, 'Expresa su sexualidad en actividades sociales de forma de mantener buena autoestima y respetando la individualidad de quienes le rodean.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 26, 'Comprende los riesgos físicos y emocionales de una conducta sin autocontrol.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 27, 'Comprende como sus actividades afectan su desarrollo, y escoge las que les permitan preservar su organismo.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 28, 'Distribuye su tiempo entre actividades físicas y mentales, entre acción y pasividad, entre la soledad y el compartir.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 29, 'Acude con frecuencia al aire libre para efectuar actividades deportivas o recreativas y disfruta su relación con el medio natural.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 30, 'Aprovecha los recursos del aire libre y sus capacidades y evita utilizar los del medio urbano.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 31, 'Comprende cómo su accionar afecta el medio, se esfuerza por mejorarlo.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 32, 'Comprende lo perfecto de su persona y agradece a Dios por sus posibilidades y potencialidades.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 33, 'Identifica las actividades que son cónsonas con la imagen que desea de sí y las lleva a cabo.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 34, 'Se involucra en su comunidad para mejorarla'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 35, 'Ejecuta acciones para lograr beneplácito e higiene a través del baño y el orden.'),
  ('tropa'::public.rama_scout, 'Corporalidad', 1, 36, 'Manifiesta en su accionar su preocupación por cuidar objetos y espacios.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 1, 'Analiza su uso del tiempo y se impone correctivos.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 2, 'Busca recursos alternos, para lograr su bienestar, y que le permiten preservar o mejorar el ambiente'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 3, 'En su tiempo libre incluye lapsos para descansar acordes con sus lapsos de actividad.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 4, 'Describe sus habilidades y debilidades orgánicas y reconoce medios para mejorarlas.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 5, 'Expone las normas (de seguridad, sanitarias, gerencia, operación) que hay que seguir en el trabajo escogido y por qué existen'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 6, 'Discute con otros la evolución del organismo humano y como ello influye en la conducta de las personas.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 7, 'Identifica medios para adquirir habilidades y contacta a quienes las proveen.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 8, 'Se alimenta en forma balanceada.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 9, 'Respeta sus horas de sueño.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 10, 'Mantiene un programa de acción que está balanceado entre lo físico, lo social y lo reflexivo.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 11, 'Disfruta estar en grupo y la soledad.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 12, 'Disfruta la práctica de actividades físicas fuera de su entorno.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 13, 'Pertenece a grupos cuyos propósitos deportivos y recreativos, comparte'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 14, 'Cuida la vegetación cuando realiza actividades en un medio natural.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 15, 'Reconoce los aspectos positivos que los demás ven en él.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 16, 'Se vincula con grupos y acciones que le hacen sentirse bien y le aportan a su desarrollo personal.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 17, 'Hace un balance positivo de sus logros y actividades.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 18, 'Identifica factores que pueden perjudicar su salud y los evita.'),
  ('comunidad'::public.rama_scout, 'Corporalidad', 1, 19, 'Se esfuerza en recoger todo lo utilizado para estudiar, trabajar, vestirse.'),
  ('clan'::public.rama_scout, 'Corporalidad', 1, 1, 'Administra el tiempo equilibradamente entre sus diversas obligaciones, practicando además formas apropiadas de descanso.'),
  ('clan'::public.rama_scout, 'Corporalidad', 1, 2, 'Conoce su organismo, lo conserva armónicamente en buen estado y desarrolla sus posibilidades físicas, mentales y sociales.'),
  ('clan'::public.rama_scout, 'Corporalidad', 1, 3, 'Crea formas de mejorar su estado físico y la de sus compañeros tomando en cuenta las limitaciones de cada individuo'),
  ('clan'::public.rama_scout, 'Corporalidad', 1, 4, 'Participa en actividades deportivas y recreativas en un medio ambiente natural, conviviendo armónicamente con ese ambiente.'),
  ('clan'::public.rama_scout, 'Corporalidad', 1, 5, 'Valora y mantiene una imagen adecuada de sí mismo, y cuida la higiene personal y la de su entorno.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 1, 'Divulga a otros pasajes de su vida familiar.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 2, 'Se esfuerza por no desperdiciar los materiales que utiliza'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 3, 'Relata una vivencia, exponiendo los hechos en secuencia.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 4, 'Participa en la invención colectiva de actividades para la Manada.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 5, 'Participa en la discusión de cómo mejorar una actividad ya efectuada en la Manada.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 6, 'Utiliza la creación a través de la mano para dar a conocer sus sentimientos.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 7, 'Contribuye con otros en el orden y limpieza del local de la unidad/Grupo.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 8, 'Elabora un dibujo donde refleja su comunidad local.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 9, 'Crea objetos que demuestran su interés en que no se maltrate el entorno.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 10, 'Participa con gusto en actividades con sus iguales de otras Unidades.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 11, 'Representa su comprensión de fechas importantes.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 12, 'Acompaña de buena gana a sus padres y hermanos cuando van a eventos de organizaciones diferentes a los Scouts.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 13, 'Expresa gráficamente como debe vivir el hombre en su medio ambiente.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 14, 'Se esfuerza por mejorar su labor en su casa.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 15, 'Crea historietas para explicar cómo resolver situaciones de su comunidad.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 16, 'Describe manifestaciones culturales del país y sus protagonistas.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 17, 'Utiliza la representación gráfica para mostrar la labor que cumple en su casa en forma regular.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 18, 'Amplía las ideas de otros, complementándolas con las suyas.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 19, 'Elabora objetos de su invención, para decorar su cuarto.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 20, 'Aprovecha actividades fuera de su casa y del local Scout, para conocer la geografía, la gente, y el medio natural.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 21, 'Obtiene insignias libremente escogida y apoyado por sinodales de la comunidad.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 22, 'Recurre a la verbalización para dar a conocer sus ideas de cómo resolver un problema de su edificio o calle.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 23, 'Asume tareas específicas en la decoración y limpieza de su hogar.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 24, 'Estudia su entorno cuando realiza actividades en ambientes naturales, sin modificarlos o dañarlos'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 25, 'Se integra a equipos de acción de su escuela.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 26, 'Ayuda a los más jóvenes a prepararse para trabajar en el mantenimiento del local y equipo, en forma sistemática.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 27, 'Entiende por qué se deben botar los desperdicios en lugares destinados a ello'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 28, 'Se mantiene activo e integrado cuando acude a actividades de otras organizaciones de las cuales no es miembro frecuente.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 29, 'Describe cambios que ha visto en su edificio, barrio, que son buenos para su familia.'),
  ('manada'::public.rama_scout, 'Creatividad', 2, 30, 'Prepara ciertos alimentos para su familia.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 1, 'Resuelve problemas de ingenio.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 2, 'Aporta ideas propias a las actividades de Patrulla, razonando su escogencia.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 3, 'Crea objetos que son útiles en la vida al aire libre, para tener bienestar.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 4, 'Elabora reportes sobre sus aprendizajes sobre la conservación del entorno y los da a conocer a otros.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 5, 'Realiza actividades con sus iguales, para conocer nuevos lugares y explorarlos.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 6, 'Utiliza medios no verbales para divulgar su punto de vista.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 7, 'Contribuye con otros en la mejora de su habitación y hogar.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 8, 'Asume nuevas tareas en su patrulla una vez que domina y ejerce con propiedad las anteriores.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 9, 'Trabaja solo y en Patrulla para adquirir habilidades y conocimientos nuevos.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 10, 'Diseña actividades para acercarse a otras nacionalidades y las disfruta.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 11, 'Comparte con otros miembros de su Patrulla una labor determinada.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 12, 'Participa activamente en el Consejo de Patrulla asumiendo una tarea concreta.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 13, 'Escoge su participación en un servicio, tomando en cuenta sus intereses y los demás miembros de la Patrulla.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 14, 'Participa en la solución de problemas y tareas buscando vías nuevas en cada ocasión.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 15, 'Promueve y participa en visitas a centros de trabajo junto con sus iguales.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 16, 'Recopila y/o utiliza bienes de servicios relacionados con su interés laboral y determina ventajas y desventajas observadas.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 17, 'Resume los puntos que considera importantes de una charla o visita y expresa por qué los escogió.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 18, 'Aprovecha ideas de otros para crear nuevas soluciones a situaciones de rutina.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 19, 'Elabora un listado de normas que deben regir la producción de un bien o servicio.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 20, 'Expone verbalmente a sus iguales, cómo se siente ante situaciones novedosas.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 21, 'Organiza en su Patrulla un proyecto de mejora del medio ambiente y lo lleva a cabo.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 22, 'Prepara el ambiente de reuniones, de forma que los asistentes lo perciban grato.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 23, 'Describe con propiedad los aportes de Venezuela a la comunidad internacional de hoy.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 24, 'Contribuye a la mejora de su hogar a través de reparación de algo específico.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 25, 'Comparte con miembros de otras Tropas, un servicio.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 26, 'Participa en labores nuevas que le reportan aprendizaje de nuevos conocimientos y destrezas.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 27, 'Busca información sobre los orígenes de la nación moderna, e interpreta la interdependencia de los hechos.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 28, 'Informa a sus mayores los logros en sus tareas del equipo.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 29, 'Participa en eventos fuera de su Unidad, y comparte con personas diferentes a las habituales.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 30, 'Se informa de los cambios positivos que se observan en su comunidad.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 31, 'Se encarga de ciertos trabajos de mantenimiento, bajo guía de un conocedor.'),
  ('tropa'::public.rama_scout, 'Creatividad', 2, 32, 'Promueve en la Tropa la ejecución de actividades fuera de lo urbano, a lugares no conocidos.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 1, 'Se plantea más de una forma para resolver los problemas sobre los cuales desea actuar.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 2, 'Recorre parajes no conocidos y se vincula con los habitantes para conocer su estilo de vida.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 3, 'Participa en discusiones con sus iguales y propone vías de acción para atender el tema.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 4, 'Participa con ideas propias y novedosas, en discusiones destinadas a organizar actividades comunitarias o laborales'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 5, 'Busca información sobre procesos que están cambiando en el país, y analiza lo que conoce.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 6, 'Investiga cuáles organizaciones existen en su comunidad para desempeño de actividades productivas y realiza un proyecto en alguna de ellas.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 7, 'Comunica a adultos no Scouts lo que piensa y siente, luego de participar en un proyecto social.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 8, 'Busca información de acciones que se estén realizando en otros lugares para ayudar a mejorar las condiciones de vida.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 9, 'Contribuye al éxito de proyectos de otros miembros de la Unidad, que hagan aportes a mejorar la calidad de vida de otros o propia.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 10, 'Se relaciona con instituciones o personas para investigar los logros del país y a sus principales actores.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 11, 'Se prepara antes de asumir labores para las cuales requiere destrezas que no tiene.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 12, 'Se involucra en labores de mantenimiento y decoración de locales donde realiza actividades'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 13, 'Se vincula con jóvenes de otros Clanes u organizaciones para producir un resultado previamente definido.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 14, 'Invita a su Unidad a personas de otras organizaciones para compartir actividades'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 15, 'Investiga las oportunidades a su alcance, de estudio en base a sus intereses y medios para completarlos.'),
  ('comunidad'::public.rama_scout, 'Creatividad', 2, 16, 'Describe el proceso productivo en el cual se ha vinculado incluyendo como su labor le agrega valor al bien o servicio que se entrega'),
  ('clan'::public.rama_scout, 'Creatividad', 2, 1, 'Actúa con agilidad mental ante las situaciones más diversas, desarrollando su capacidad de pensar, innovar y aventurar.'),
  ('clan'::public.rama_scout, 'Creatividad', 2, 2, 'Analiza diferentes tipos de trabajo que están presentes en su entorno, determinando cómo cada uno de ellos contribuye a la sociedad, las normas que lo rigen, y cómo responden a sus propios intereses.'),
  ('clan'::public.rama_scout, 'Creatividad', 2, 3, 'Expone lo que piensa y siente a través de los distintos medios de expresión, creando en los ambientes donde actúe, espacios gratos que faciliten el encuentro y el entendimiento entre las personas.'),
  ('clan'::public.rama_scout, 'Creatividad', 2, 4, 'Reconoce y analiza los eventos y conmemoraciones de carácter local, regional y/o nacional, que persiguen resaltar el acervo cultural, la historia, los personajes, importantes y la geografía del país.'),
  ('clan'::public.rama_scout, 'Creatividad', 2, 5, 'Conoce y aplica diversas formas de asociación y organización para desempeñar actividades productivas.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 1, 'Identifica cuando una conducta está de acuerdo con los valores Scouts.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 2, 'Escoge el momento en que desea pasar las pruebas en la Manada.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 3, 'Explica a los más nuevos qué quiere decir la Ley de la Manada.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 4, 'Explica la Ley y la Promesa refiriéndose a conductas válidas en la sociedad.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 5, 'Ofrece a sus padres su ayuda para las tareas derivadas de la vida familiar'),
  ('manada'::public.rama_scout, 'Carácter', 3, 6, 'Acepta las normas impuestas por los adultos para mejorar la calidad de vida.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 7, 'Sigue las sugerencias de sus mayores para mejorar su conducta.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 8, 'Informa a sus mayores como va a realizar una tarea que se le asigna.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 9, 'Informa a los adultos scouts que lo acompañan, las pruebas y especialidades que quiere aprender'),
  ('manada'::public.rama_scout, 'Carácter', 3, 10, 'Describe que le gusta más de lo que hace y explica su utilidad.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 11, 'Lista lo que le gusta y lo que no le gusta de sus resultados.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 12, 'Escucha a sus mayores cuando le dicen que debe por hacer mejor alguna cosa.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 13, 'Hace dibujos de su familia y se expone a sí mismo como parte de ella.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 14, 'Participa con ideas cuando se analiza la conducta de los miembros de su Unidad.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 15, 'Pide participar en actividades nuevas.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 16, 'Obedece las normas en juegos y vida al aire libre.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 17, 'Demuestra que aplica los valores Scouts en sus actividades con su familia.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 18, 'Describe con propiedad las instituciones de su comunidad, con las que está vinculado.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 19, 'Da reconocimiento a sus pares, cuando otro niño se destaca ejecutando acciones diferentes a las que acostumbra.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 20, 'Opina sobre su conducta ante normativas escolares y familiares.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 21, 'Determina el conocimiento y las habilidades con las cuales quiere pasar a la siguiente Unidad.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 22, 'Elabora un conjunto de normas para hacer bien sus tareas en ella'),
  ('manada'::public.rama_scout, 'Carácter', 3, 23, 'Identifica un error y trabaja para corregirlo.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 24, 'Da a conocer cuando ha terminado una tarea que se le ha asignado, para que otros aprendan como hacerlo.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 25, 'Participa en la toma de decisiones para definir las habilidades que quiere aprender un tiempo libre.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 26, 'Ofrece su ayuda en las actividades que realiza con habilidad.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 27, 'Reconoce a sus pares cuando estos se destacan actuando con valores scouts'),
  ('manada'::public.rama_scout, 'Carácter', 3, 28, 'Enuncia una cosa que desea hacer mejor y solicita ayuda para ello.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 29, 'Manifiesta su alegría cuando es llamado a colaborar.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 30, 'Asume una tarea de orden dentro de su casa, y la cumple a cabalidad.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 31, 'Se plantea lo que desea hacer cuando se integra a un grupo de iguales y evalúa cómo lo ha hecho.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 32, 'Repite las tareas hasta que está satisfecho con su logro.'),
  ('manada'::public.rama_scout, 'Carácter', 3, 33, 'Participa en actos públicos donde demuestra lo que sabe hacer bien'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 1, 'Demuestra en sus actos lealtad y veracidad.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 2, 'Asume una tarea específica en su Patrulla y la lleva a cabo en forma constante y cada vez mejor.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 3, 'Acepta las decisiones de la Patrulla cuando están de acuerdo con los valores Scouts.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 4, 'Razona sus respuestas.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 5, 'Evalúa sus acciones en relación con las normas que ha ayudado a definir.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 6, 'Elabora un horario para adquirir habilidades y lo lleva a cabo junto con otros miembros de la Unidad.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 7, 'Solicita a sus mayores, opinión sobre sus logros y medios para perfeccionarlas.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 8, 'Se propone alcanzar algo definiendo cuan bien lo quiere hacer.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 9, 'Toma decisiones para mejorar una tarea que ha realizado.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 10, 'Asume funciones para las cuales se ha preparado.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 11, 'Evita comprometerse con responsabilidades para las cuales no posee las habilidades necesarias.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 12, 'Acepta los comentarios positivos que los demás hagan de sí, de una manera constructiva.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 13, 'Identifica tanto las cosas buenas que ha hecho, como las que debe mejorar.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 14, 'Mantiene al día el control de su progreso personal, en aquello que le gusta.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 15, 'Explica con ejemplos la importancia de vivir de acuerdo con la Ley y la Promesa, y los utiliza en su vida cotidiana.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 16, 'Reconoce el valor de la heterogeneidad de los miembros de la patrulla.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 17, 'Aplica los valores Scouts cuando determina las normas que deben regir a la Patrulla.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 18, 'Se plantea nuevas formas de vida para su vida adulta y se prepara para ella.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 19, 'Vigila el correcto uso y mantenimiento de los aparatos eléctricos del hogar, para ahorro de energía'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 20, 'Identifica un defecto en su forma de ser y planifica como corregirlo.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 21, 'Emprende una tarea y consulta cómo puede hacerla mejor que en el pasado.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 22, 'Colabora con otros para que dominen una tarea que sabe hacer bien.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 23, 'Acepta las observaciones de oro cuando se le pide mejorar su desempeño.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 24, 'Se muestra satisfecho cuando hace un esfuerzo por actuar bien, sin importar el resultado.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 25, 'Describe todos los logros que ha alcanzado hasta este momento de su vida y cuales quiere alcanzar.'),
  ('tropa'::public.rama_scout, 'Carácter', 3, 26, 'Se prepara con ahínco y acepta los resultados como expresión de su mejor esfuerzo.'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 1, 'Vela porque en su Unidad todos vivan de acuerdo con los Valores Scouts.'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 2, 'Se responsabiliza por un proyecto para la mejora de un ambiente natural deteriorado'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 3, 'Se vincula con centros de trabajo, haciendo pasantías y determina las características de la labor a diferentes niveles de la organización.'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 4, 'Se responsabiliza por sus acciones.'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 5, 'Participa en establecer normas y se esfuerza en cumplirlas en forma razonada.'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 6, 'Rinde informe del resultado de las labores que asume y lo discute con sus iguales'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 7, 'Lista sus logros y las mejoras que desea en cada tarea que asume'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 8, 'Elabora una meta para su crecimiento personal.'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 9, 'Busca trabajar al lado de personas con más experiencia, para aprender de ellas.'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 10, 'Se autoevalúa ante sus compañeros de Unidad, y describe sus destrezas.'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 11, 'Busca la opinión de otros cuando considera que su labor no es lo que él esperaba.'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 12, 'Expresa con libertad lo que disfruta y le gusta.'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 13, 'Enuncia su vida futura mostrando una imagen positiva de sí mismo.'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 14, 'Se expresa de sí mismo con calificativos positivos.'),
  ('comunidad'::public.rama_scout, 'Carácter', 3, 15, 'Utiliza productos del país que satisfacen sus necesidades.'),
  ('clan'::public.rama_scout, 'Carácter', 3, 1, 'Actúa de manera consecuente con los valores que inspiran la Ley y la Promesa Scouts, y construye su proyecto de vida en base a dichos valores.'),
  ('clan'::public.rama_scout, 'Carácter', 3, 2, 'Demuestra sus capacidades personales para desempeñar cualquier labor que asume, en forma responsable, en su equipo, y con deseos de búsqueda constante del perfeccionamiento'),
  ('clan'::public.rama_scout, 'Carácter', 3, 3, 'Mantiene autenticidad al demostrar coherencia entre su pensamiento, su expresión verbal y el resultado de su acción creadora.'),
  ('clan'::public.rama_scout, 'Carácter', 3, 4, 'Asume la vida como un proceso constante de perfectibilidad, asumiendo la responsabilidad que tiene para que se dé y para que se alcance sus logros.'),
  ('clan'::public.rama_scout, 'Carácter', 3, 5, 'Identifica sus posibilidades y limitaciones, aceptándose con capacidad de autocrítica y manteniendo a la vez una buena imagen de sí mismo.'),
  ('clan'::public.rama_scout, 'Carácter', 3, 6, 'Asume la responsabilidad de su propia formación'),
  ('clan'::public.rama_scout, 'Carácter', 3, 7, 'Busca medios para conocer más profundamente a su país, demostrando orgullo por los logros alcanzados por éste.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 1, 'Se observa a sí mismo y comprende que es único.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 2, 'Realiza actividades de diversión cuidando no dañar animales y plantas'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 3, 'Le interesa conocer a otros.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 4, 'Plantea sus ideas francamente.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 5, 'Comparte con niños y niñas de su edad, que acaba de conocer, en un ambiente de amistad.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 6, 'Comparte con alegría el afecto de sus padres y hermanos.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 7, 'Comparte sus éxitos con su familia y acepta sus fracasos como parte del crecimiento.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 8, 'Ejerce su capacidad de cambio a la vez que se siente tranquilo.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 9, 'Describe como le gustaría fuera su escuela, para aprender mejor.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 10, 'Explica cómo se puede mantener la belleza de la naturaleza.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 11, 'Se quiere a sí mismo y descubre su propia capacidad para relacionarse con otros.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 12, 'Elabora objetos que expresan sentimientos positivos ante el país.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 13, 'Se relaciona con otras personas francamente (sin manipular).'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 14, 'Muestra afecto a los demás sin dejar de apreciarse a sí mismo.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 15, 'Disfruta actividades con niños y niñas de su edad, en un ambiente social.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 16, 'Participa en la vida familiar demostrando amor por cada uno.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 17, 'Comparte con sus hermanos actividades y objetos, siendo cuidadoso.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 18, 'Describe las costumbres de grupos indígenas del país, de partes lejanas.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 19, 'Expresa sus sentimientos libremente.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 20, 'Piensa independientemente'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 21, 'Obedece con disciplina y razonadamente'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 22, 'Expresa sus pensamientos y acepta nuevas ideas'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 23, 'Conversa con sus familiares para saber qué piensan de su labor en la casa y cómo los beneficia.'),
  ('manada'::public.rama_scout, 'Afectividad', 4, 24, 'Cuida animales y plantas a su alcance.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 1, 'Identifica los cambios en su desarrollo sexual y los acepta con tranquilidad.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 2, 'Se involucra en proyectos conservacionistas organizados por la Unidad.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 3, 'Acepta su realidad y es feliz en ella.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 4, 'Se acerca a los demás sin temor a ideas nuevas y sin timidez.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 5, 'Descubre que el amor es la base de las relaciones humanas y centro de su felicidad.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 6, 'Acepta la autoridad de sus padres basada en su experiencia y en el amor.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 7, 'Comprende que su futuro está fuera de su casa actual y con el amor de los suyos.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 8, 'Lee para buscar su desarrollo personal'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 9, 'Escoge lo que quiere leer.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 10, 'Ve en sí mismo fuentes de su propio valor.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 11, 'Diseña actividades con sus iguales para preservar la naturaleza'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 12, 'Practica expresiones de afecto.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 13, 'Explica su desarrollo sexual, así como el de otro sexo.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 14, 'Colabora en la preservación de espacios para la vida natural.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 15, 'Acepta y comprende el punto de vista y la verdad de los demás.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 16, 'Expresa su visión del mundo y la acepta como propia.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 17, 'Participa en actividades que pretenden la felicidad ajena, entendiendo en ellas un acto de amor.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 18, 'Manifiesta alegría por los logros de sus familiares.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 19, 'Acude a sus padres y hermanos mayores en busca de respuestas a sus inquietudes.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 20, 'Expresa satisfacción por los nuevos conocimientos y habilidades adquiridas.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 21, 'Expresa amor sin imponer condiciones apoyado en la pareja.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 22, 'Vela por el cumplimiento de normas y costumbres del país, dentro de su unidad.'),
  ('tropa'::public.rama_scout, 'Afectividad', 4, 23, 'Conversa con sus padres y profesores o tutores los intereses del momento y su visión de su futuro.'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 1, 'Se relaciona con personas de otro sexo en forma grata y con afecto por parte de los dos.'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 2, 'Entiende que el amor en una relación se basa en el respeto y en la necesidad de desarrollarse'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 3, 'Descubre y desarrolla sus capacidades de autodominio'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 4, 'Ayuda y recibe ayuda de otros, obteniendo de ellos un aprendizaje.'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 5, 'Reconoce en los demás el derecho a ser distintos.'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 6, 'Comprende que su felicidad personal gira en torno a su capacidad para amar.'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 7, 'Manifiesta su felicidad y amor a su pareja'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 8, 'Respeta las diferencias de carácter y de intereses de sus familiares.'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 9, 'Involucra a sus padres en los eventos importantes para sí.'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 10, 'Participa con su familia en momentos de convivencia diaria.'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 11, 'Acepta el mérito de su propio éxito, sin hacer alarde de ello.'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 12, 'Es responsable de la mejora de su hogar, en compañía de los adultos.'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 13, 'Ayuda a los más jóvenes en sus tareas, y en el uso del tiempo libre en forma sana y divertida.'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 14, 'Se acerca a sus padres en momentos de felicidad y tristeza para dar y buscar apoyo.'),
  ('comunidad'::public.rama_scout, 'Afectividad', 4, 15, 'Practica actividades en su comunidad y se integra con grupos humanos diferentes.'),
  ('clan'::public.rama_scout, 'Afectividad', 4, 1, 'Conoce, acepta y respeta su sexualidad y la de las personas de otro sexo como expresión de amor.'),
  ('clan'::public.rama_scout, 'Afectividad', 4, 2, 'Demuestra orgullo de ser venezolano, a través de adoptar las normas y costumbres que identifican a la comunidad nacional, y conociendo las instituciones que la forman, a la vez que acepta las demás nacionalidades y costumbres'),
  ('clan'::public.rama_scout, 'Afectividad', 4, 3, 'Demuestra conducta asertiva y una actitud afectuosa hacia las demás personas, sin inhibiciones y sin perjuicio de la propia persona.'),
  ('clan'::public.rama_scout, 'Afectividad', 4, 4, 'Se integra a grupos, asociaciones u organizaciones para el desempeño de actividades productivas, de servicio o de aporte.'),
  ('clan'::public.rama_scout, 'Afectividad', 4, 5, 'Se integra a relaciones sociales y construye su felicidad personal en el amor.'),
  ('clan'::public.rama_scout, 'Afectividad', 4, 6, 'Reconoce la familia como base de la sociedad, convirtiendo la suya en una comunidad de amor conyugal, filial y fraterno.'),
  ('clan'::public.rama_scout, 'Afectividad', 4, 7, 'Adapta sus actividades para que todos puedan participar y sentirse bien con lo que hacen.'),
  ('clan'::public.rama_scout, 'Afectividad', 4, 8, 'Mantiene un estado interior de libertad, equilibrio y madurez emocional'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 1, 'Muestra respeto por el país y las personas que en él habitan'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 2, 'Conversa con sus padres sobre las normas que se le piden cumpla, para saber el porqué de ellas.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 3, 'Aplica la Ley de la Manada en su vida diaria.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 4, 'Reconoce los platos típicos de diferentes partes del país'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 5, 'Cuida el uso del material, de acuerdo con lo que se le pide.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 6, 'Explica a otros como mejorar el medio ambiente de su comunidad'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 7, 'Se acerca a nuevos miembros de su Unidad y salón para entablar amistad.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 8, 'Expresa oralmente consejos que daría a un familiar para que hiciera un buen trabajo.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 9, 'Contribuye al mantenimiento del equipo de la Unidad.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 10, 'Muestra un comportamiento adecuado al viajar en transporte público.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 11, 'Obedece las instrucciones que le son dadas.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 12, 'Identifica las normas que debe cumplir para vivir en su barrio, edificio, calle'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 13, 'Cumple con las tareas que se le asignan'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 14, 'Rehace de buen grado el trabajo cuando se le orienta a mejorar.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 15, 'Expresa ante varias personas, lo que deduce de su observación sobre las tareas de un artesano.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 16, 'Conoce a miembros de su comunidad que son originarios de otros países.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 17, 'Comprende la importancia de la paz entre los pueblos'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 18, 'Obedece las órdenes de sus padres y maestros.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 19, 'Apoya a la Unidad en su trabajo, para el mantenimiento de local y equipo, sin requerir que se le ordene.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 20, 'Demuestra amistad a los miembros de otros grupos Scouts.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 21, 'Participa en actos conmemorativos patrios.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 22, 'Discute con sus iguales en qué contribuyen al bienestar de las personas los trabajos de familiares.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 23, 'Acepta las normas de su casa, escuela y su Unidad.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 24, 'Comprende las razones de las normas que debe cumplir'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 25, 'Comparte con otros miembros de su Unidad, expresiones de cultura de otros países.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 26, 'Aplica las normas de conducta.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 27, 'Aplica en las actividades lo aprendido para hacer buen uso de los equipos.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 28, 'Se acerca a personas de la sociedad que contribuyen al bienestar colectivo para conocer su labor'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 29, 'Se acerca a niños de su edad, para realizar juegos y otras actividades que le atraen.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 30, 'Conversa con sus padres sobre la importancia de cuidar las áreas verdes.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 31, 'Cuida los materiales que le entrega el Grupo, para hacer actividades.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 32, 'Ayuda a personas no conocidas al hacer uso del transporte público.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 33, 'Se interesa en adquirir habilidades de acuerdo a su edad e intereses.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 34, 'Pregunta a sus padres, maestros, como se efectúan las tareas que le han sido asignadas'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 35, 'Observa con cuidado las normas que le son dadas cuando se le asigna una tarea.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 36, 'Se esfuerza por mejorar sus tiempos y cantidad de trabajo.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 37, 'Utiliza los símbolos de la hermandad mundial y conoce su significado.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 38, 'Reconoce a figuras de otros países que han hecho aportes a Venezuela'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 39, 'Disfruta de compartir con personas de otras latitudes'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 40, 'Reconoce en los adultos la experiencia que tienen.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 41, 'Participa a gusto en actividades con sus iguales de otras unidades'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 42, 'Expresa como su familia y él conviven en armonía con la naturaleza.'),
  ('manada'::public.rama_scout, 'Sociabilidad', 5, 43, 'Propone a su familia adoptar normas que le han dado resultado en otros medios.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 1, 'Solicita la ayuda de personas ajenas al Grupo para aprender habilidades, que requieran a un experto.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 2, 'Ayuda a la patrulla a evaluar cómo es la conducta de sus integrantes y propone correctivos.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 3, 'Hace esfuerzos por ser ejemplo de la conducta que se acuerde en su equipo de iguales.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 4, 'Comparte con sus iguales las vivencias en otras partes del país.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 5, 'Pone en práctica lo que aprende para hacer buen uso de los materiales que utiliza en su casa y en la escuela.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 6, 'Acude a sus mayores cuando considera que se ha violado un derecho de alguien cercano.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 7, 'Comparte con otros jóvenes de su edad, en forma grata, aún sin ser amigos.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 8, 'Junto con sus iguales adopta el cuidado de un ser vivo de su comunidad.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 9, 'Identifica lo que la sociedad le da para su beneficio'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 10, 'Identifica por lo menos una labor productiva de su interés e investiga oportunidades en su entorno.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 11, 'Utiliza con cuidado los recursos del medio que debe utilizar en su escuela.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 12, 'Hace buen uso de las áreas comunes y de los parques públicos.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 13, 'Acepta la dirección de personas más experimentadas, cuando asume tareas nuevas.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 14, 'Conoce sus habilidades y las que quisiera tener'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 15, 'Identifica cuales tareas puede asumir con mínima preparación sin que se corran riesgos.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 16, 'Se fija niveles de excelencia al aprender nuevas destrezas.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 17, 'Promueve la participación de su Patrulla en las actividades Institucionales.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 18, 'Conoce el aporte de figuras venezolanas a otros países del continente'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 19, 'Respeta las opiniones diferentes a la suya y busca puntos de encuentro.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 20, 'Asume las tareas y deberes que se derivan de su vinculación a la Patrulla.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 21, 'Participa en actividades destinadas a mejorar el entorno, con Patrullas de otros Grupos.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 22, 'Identifica normas concretas de convivencia con animales y plantas que no están en cautiverio.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 23, 'Reconoce las manifestaciones culturales de su región, en aspectos como canto, danza, artesanía.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 24, 'Practica algunas manifestaciones de cultura de su región.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 25, 'Explica normas o costumbres del país, que identifican a sus habitantes'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 26, 'Propone y discute con su Patrulla las normas que deben regir sus tareas dentro de ella'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 27, 'Se prepara junto a su Patrulla para participar en actividades conservacionistas.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 28, 'Cumple las normas básicas para la convivencia armónica con su medio social.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 29, 'Integra a sus actividades Scouts recursos provenientes de la comunidad, sin perjuicio de ésta.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 30, 'Se interesa por comprender como se cumplen las normas en la comunidad donde vive, y busca el origen de su vigencia actual.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 31, 'Se preocupa por mejorar su vivencia de los valores éticos.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 32, 'Utiliza los recursos disponibles en el lugar del campamento, impactando lo menos posible el ambiente.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 33, 'Adquiere conocimientos para hacer buen uso de los recursos necesarios para lograr bienestar.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 34, 'Valora positivamente los esfuerzos que se hagan en el país, para su mejora'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 35, 'Asiste a eventos en su comunidad para conocer mejor su país.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 36, 'Se relaciona con integrantes de otras organizaciones para conocer su labor.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 37, 'Reconoce las instituciones de servicio de su comunidad y el papel que deben jugar'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 38, 'Comprende al aporte de Venezuela al desarrollo de otros países.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 39, 'Reconoce los recursos de su comunidad local y como puede acceder a ellos.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 40, 'Orienta a sus iguales para utilizar adecuadamente las instalaciones de uso comunitario.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 41, 'Participa activamente en proyectos elaborados por los más experimentados, y para los cuales puede dar aportes positivos'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 42, 'Asume tareas concretas cuando está seguro de que tiene suficiente preparación.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 43, 'Busca conocer las habilidades y conocimientos para asumir tareas que son delicadas o que solo pueden hacerse previa preparación personal.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 44, 'Se involucra con nuevas tareas cuando domina las que puede realizar en un momento determinado.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 45, 'Se interesa por conocer las características del Escultismo en otras latitudes.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 46, 'Estudia la realidad de otros pueblos'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 47, 'Defiende la libre expresión de los hombres.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 48, 'Plantea a sus padres y Adultos scouts sus opiniones, acatando las instrucciones que le son dadas.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 49, 'Aplica en su casa actitudes, habilidades y conocimientos desarrolladas en los Scouts.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 50, 'Identifica cuales acciones conservacionistas deben realizarse para mejorar su localidad.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 51, 'Participa en proyectos desarrollo comunitario de carácter interinstitucional.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 52, 'Promueve en la Unidad actividades de educación de la comunidad en el cuido del medio ambiente.'),
  ('tropa'::public.rama_scout, 'Sociabilidad', 5, 53, 'Contribuye en el establecimiento de reglas y normas de los grupos a los cuales pertenece.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 1, 'Participa en eventos para dar a conocer los valores del país a personas de otras latitudes.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 2, 'Asume una actitud crítica ante la conducta de líderes y figuras públicas de su país.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 3, 'Identifica normas que desea cambiar y razona su escogencia.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 4, 'Se involucra en acciones de grupos, para el análisis de los valores éticos que deben regir la conducta humana'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 5, 'Se integra activamente en un proyecto de mejora del medio ambiente, sugiriendo acciones concretas.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 6, 'Conoce organizaciones sociales de servicio de su comunidad, en las cuales puede prestar ayuda.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 7, 'Junto a la Unidad y su comunidad define acciones a seguir para restituir las condiciones de vida de un hábitat natural.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 8, 'Participa en actividades de servicio que se llevan a cabo en el medio donde se encuentra.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 9, 'Realiza un servicio junto con la comunidad para ayudar a conservar el medio ambiente'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 10, 'Se integra a actividades al aire libre y vigila que no sea contaminado'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 11, 'Utiliza los mecanismos e instancias, para la defensa del individuo.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 12, 'Reconoce los recursos que existen en su comunidad regional, y los cuidados que deben brindársele para su preservación'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 13, 'Se integra a grupos que mantienen instalaciones de uso comunal.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 14, 'Elabora proyectos de servicio a la comunidad.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 15, 'Asume compromisos con su comunidad cuando está convencido que le interesan y le son de provecho'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 16, 'Invita a jóvenes de otras instituciones para que se integren a sus proyectos'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 17, 'Se mantiene involucrado con una tarea, perfeccionando su desempeño y proporcionando nuevas alternativas'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 18, 'Mantiene contacto con miembros de la Hermandad Scout más allá de las fronteras.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 19, 'Se vincula con proyectos para la integración de los países.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 20, 'Se integra a acciones para defender la paz en el país y en el mundo.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 21, 'Identifican las autoridades que conducen la sociedad en lo social, escolar, religioso, etc.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 22, 'Acata las leyes vigentes a pesar de no considerarlas justas y busca las razones para su puesta en vigencia'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 23, 'Expresa a sus iguales la importancia de convivir con el medio para la preservación de la especie.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 24, 'Se integra a equipos de trabajo para defender sus derechos y ejercer sus deberes ciudadanos.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 25, 'Recorre la geografía del país, según sus posibilidades.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 26, 'Se integra a equipos de acción de bienestar colectivo de permanencia en el tiempo.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 27, 'Se acerca a nacionales de otros países y disfruta su compañía.'),
  ('comunidad'::public.rama_scout, 'Sociabilidad', 5, 28, 'Acepta las normas sociales sin renunciar al derecho de poder cambiarlas.'),
  ('clan'::public.rama_scout, 'Sociabilidad', 5, 1, 'Utiliza adecuadamente los recursos que le provee el entorno para el logro de su bienestar y/o el de otros, plantas, y con la mínima modificación del ambiente de estos, vigilando la preservación de la vida de animales y plantas.'),
  ('clan'::public.rama_scout, 'Sociabilidad', 5, 2, 'Vive y convive críticamente con las normas y valores que constituyen la nación, asumiendo un papel activo y constructivo ante los cambios que requerirá.'),
  ('clan'::public.rama_scout, 'Sociabilidad', 5, 3, 'Participa en la mejora del medio ambiente cuando las circunstancias lo requieran, para restituir las condiciones para la vida de los seres propios de ese lugar o de aquellos que se haya determinado adaptar, a fin de mejorar la calidad de vida y la preservación de la naturaleza.'),
  ('clan'::public.rama_scout, 'Sociabilidad', 5, 4, 'Genera acciones que permiten utilizar adecuadamente los recursos del país (renovables o no) para el bienestar colectivo e individual, sin perjuicio el uno del otro.'),
  ('clan'::public.rama_scout, 'Sociabilidad', 5, 5, 'Coopera en la adaptación de los espacios en los que participa y donde ejecuta actividades'),
  ('clan'::public.rama_scout, 'Sociabilidad', 5, 6, 'Participa activamente en labores requeridas en la comunidad local, regional o nacional, para mejorar la productividad y bienestar colectivos, que estén ajustadas a las normas sociales y éticas, y los valores que le son propios'),
  ('clan'::public.rama_scout, 'Sociabilidad', 5, 7, 'Promueve la cooperación internacional, la hermandad mundial y el encuentro de los pueblos luchando por la comprensión y la paz.'),
  ('clan'::public.rama_scout, 'Sociabilidad', 5, 8, 'Acepta la autoridad y respeta la disciplina que de ella se desprende.'),
  ('clan'::public.rama_scout, 'Sociabilidad', 5, 9, 'Actúa de acuerdo con las normas éticas y de buena costumbre, que da la sociedad.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 1, 'Acepta el derecho de los demás a tener diferentes intereses.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 2, 'Reconoce los símbolos Patrios y les rinde honores.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 3, 'En juegos y representaciones comparte con todos sin distingo'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 4, 'Inventa relatos sobra la amistad entre el hombre y la naturaleza'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 5, 'Le interesa conocer la vida en la naturaleza.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 6, 'Se esfuerza por hacer bien las cosas.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 7, 'Explica cómo hacer feliz a Dios.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 8, 'Reconoce las obligaciones que le impone su Fe y su Iglesia.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 9, 'Conoce sus orígenes y las tradiciones de la familia.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 10, 'Se integra a diferentes grupos humanos conociendo los gustos de sus miembros'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 11, 'Ejemplifica la importancia de mantener el equilibrio ecológico entre los seres vivos.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 12, 'Da algunas ideas de cómo se puede hacer para restituir la vida en algún lugar.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 13, 'Se muestra contento al participar en actividades con iguales de otras instituciones.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 14, 'Practica en su grupo de pares la igualdad de derechos y deberes.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 15, 'Busca dentro de sí las razones para su conducta y se esfuerza por cumplir con lo que es mejor para todos.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 16, 'Cuida a animales o plantas para que crezcan sanos.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 17, 'Vive en armonía con sus vecinos, se preocupa por ellos.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 18, 'Descubre cualidades en otras personas.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 19, 'Cumple los deberes que se derivan de su Fe según las costumbres de su Iglesia y respeta la de los demás.'),
  ('manada'::public.rama_scout, 'Espiritualidad', 6, 20, 'Participa en actividades con personas de otro género, que le permitan observar las características y valores particulares que los hacen destacarse.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 1, 'Se alegra de formar parte de un grupo y se comporta con camaradería.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 2, 'Explica como su comportamiento conservacionista lo ayuda a mejorar la calidad de vida de su familia.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 3, 'Acepta que cada persona es única, identifica las virtudes de cada quien.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 4, 'Demuestra por qué un medio ambiente perdió las condiciones para albergar vida.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 5, 'Demuestra que se esfuerza por dar un paso más, por acercarse a quienes no se le acercan'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 6, 'Participa en el Consejo de Patrulla, llegando a acuerdos sobre cómo conducirse'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 7, 'Hace de su medio un lugar que refleje la obra de Dios.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 8, 'Cumple con sus responsabilidades en la Patrulla, para que los demás sean felices.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 9, 'Reconoce en su medio a personajes que se entregan al servicio de los demás, e identifica sus cualidades'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 10, 'Comprende la importancia del respeto por la Vida'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 11, 'Compara sus principios religiosos con los Valores Scouts.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 12, 'Comprende las conmemoraciones de fechas patrias, al conocer las razones y logros del evento.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 13, 'Se esfuerza en mejorar sus habilidades.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 14, 'Tiene una visión positiva del país y con gran potencial.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 15, 'Establece comunicación con las personas más diversas con franca confianza en sí mismo y en sus ideas.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 16, 'Conoce las virtudes de diferentes razas, credos y clases sociales, aceptándolas en su realidad.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 17, 'Investiga la opinión de otros y relata las conclusiones, aun cuando difieran de las suyas'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 18, 'Realiza junto a su Unidad las acciones necesarias para restituir las condiciones de vida de un lugar.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 19, 'Protege el medio para que perdure por la eternidad.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 20, 'Participa en celebraciones de tradición en su casa y en las de sus amigos.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 21, 'Busca el avance propio y el avance de quienes le rodean, a través de valores que mejoran la calidad de vida.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 22, 'Se inspira en Dios para asumir su papel en la sociedad.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 23, 'Analiza la importancia de que el hombre viva en armonía con la naturaleza'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 24, 'Participa en actividades donde refleja su apego a la Vida.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 25, 'Participa en proyectos que le permitan mejorar la calidad de convivencia con el medio ambiente.'),
  ('tropa'::public.rama_scout, 'Espiritualidad', 6, 26, 'Expresa abiertamente su Credo de manera cotidiana según las costumbres de su Iglesia y respetando a quienes tengan otra religión'),
  ('comunidad'::public.rama_scout, 'Espiritualidad', 6, 1, 'Se comunica con personas de pensamientos diferentes de forma armónica.'),
  ('comunidad'::public.rama_scout, 'Espiritualidad', 6, 2, 'Identifica los recursos con los cuales cuenta su comunidad para el bienestar del ser humano.'),
  ('comunidad'::public.rama_scout, 'Espiritualidad', 6, 3, 'Participa en grupos humanos que, con intereses comunes, actúan como pueblo que busca la verdad.'),
  ('comunidad'::public.rama_scout, 'Espiritualidad', 6, 4, 'Entabla conversaciones con otras personas sobre cómo mejorar la forma en que vivimos.'),
  ('comunidad'::public.rama_scout, 'Espiritualidad', 6, 5, 'Descubre valores en personas de su entorno, con las cuales no comparte intereses'),
  ('comunidad'::public.rama_scout, 'Espiritualidad', 6, 6, 'Enseña a otros como la belleza de la naturaleza es manifestación de la obra de Dios.'),
  ('comunidad'::public.rama_scout, 'Espiritualidad', 6, 7, 'Busca fortaleza interior para ante los obstáculos para seguir adelante'),
  ('comunidad'::public.rama_scout, 'Espiritualidad', 6, 8, 'Busca en su interior cualidades humanas para el bienestar de otros'),
  ('comunidad'::public.rama_scout, 'Espiritualidad', 6, 9, 'Invierte tiempo para reflexionar sobre sí mismo y sobre su forma y necesidad de trascender.'),
  ('comunidad'::public.rama_scout, 'Espiritualidad', 6, 10, 'Hace concreta la manifestación personal de su Fe en obras de acción social realizadas en grupo.'),
  ('clan'::public.rama_scout, 'Espiritualidad', 6, 1, 'Dialoga con todas las personas, cualquiera sea su credo, raza o clase social, buscando establecer vínculos de comunicación entre los hombres, y un acercamiento conjunto a la verdad'),
  ('clan'::public.rama_scout, 'Espiritualidad', 6, 2, 'Practica la aceptación e igualdad sin distinción de género y aprecia como esta conducta mejora su vida'),
  ('clan'::public.rama_scout, 'Espiritualidad', 6, 3, 'Identifica en la naturaleza, en el hombre y en sí mismo, la presencia de Dios.'),
  ('clan'::public.rama_scout, 'Espiritualidad', 6, 4, 'Convive armónicamente con el medio considerando que este aspecto es importante para su propia preservación y de las demás especies, propias o no del lugar.'),
  ('clan'::public.rama_scout, 'Espiritualidad', 6, 5, 'Integra sus principios religiosos a su conducta cotidiana, estableciendo coherencia entre su Fe, su vida personal y su participación social')
on conflict (rama, area, orden) do update set
  area_orden = excluded.area_orden,
  descripcion = excluded.descripcion;

-- Verificación: la suma de metas debe igualar el catálogo de cada unidad.
do $$
declare
  v record;
  v_total integer;
begin
  for v in select rama, sum(indicadores_requeridos) as total
           from public.etapas group by rama loop
    select count(*) into v_total
    from public.indicadores_logro where rama = v.rama;
    if v.total <> v_total then
      raise exception 'La suma de metas de % (%) no coincide con su catálogo (%)',
        v.rama, v.total, v_total;
    end if;
  end loop;
end $$;

-- Validación de asignación, capacidad y rama.
create or replace function public.validar_logro_joven()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_rol public.rol_usuario;
  v_rama public.rama_scout;
  v_activo boolean;
  v_indicador_rama public.rama_scout;
  v_etapa_rama public.rama_scout;
  v_meta integer;
  v_asignados integer;
begin
  select p.rol, p.rama, p.activo
  into v_rol, v_rama, v_activo
  from public.profiles p
  where p.id = new.joven_id;

  if not found then
    raise exception 'El perfil del joven no existe';
  end if;

  if v_rol <> 'joven' then
    raise exception 'Solo los jóvenes pueden registrar logros';
  end if;

  if not v_activo then
    raise exception 'El perfil del joven está inactivo';
  end if;

  select i.rama into v_indicador_rama
  from public.indicadores_logro i
  where i.id = new.indicador_id;

  if not found then
    raise exception 'El indicador no existe';
  end if;

  if v_rama is distinct from v_indicador_rama then
    raise exception 'El indicador no pertenece a la rama del joven';
  end if;

  select e.rama, e.indicadores_requeridos
  into v_etapa_rama, v_meta
  from public.etapas e
  where e.id = new.etapa_id;

  if not found or v_etapa_rama is distinct from v_rama then
    raise exception 'La etapa no pertenece a la rama del joven';
  end if;

  if v_meta <= 0 then
    raise exception 'La etapa no tiene meta de indicadores';
  end if;

  perform pg_advisory_xact_lock(
    hashtextextended(new.joven_id::text || ':' || new.etapa_id::text, 0)
  );

  select count(*) into v_asignados
  from public.logros_joven l
  where l.joven_id = new.joven_id
    and l.etapa_id = new.etapa_id
    and l.id is distinct from new.id;

  if v_asignados >= v_meta then
    raise exception 'La etapa ya tiene su meta de indicadores completa';
  end if;

  if auth.uid() is not null and auth.uid() <> new.joven_id then
    raise exception 'No puedes registrar logros para otro joven';
  end if;

  return new;
end;
$$;

drop trigger if exists logros_joven_validar on public.logros_joven;
create trigger logros_joven_validar
before insert or update on public.logros_joven
for each row execute function public.validar_logro_joven();

grant select, insert, update, delete on public.logros_joven to authenticated;
revoke all on public.logros_joven from anon;

comment on table public.indicadores_logro is
  'Catálogo único de indicadores por unidad y área. No pertenece a una etapa.';
comment on column public.etapas.indicadores_requeridos is
  'Cantidad de indicadores que el joven debe cumplir para completar la etapa.';
comment on column public.logros_joven.etapa_id is
  'Etapa a la que el joven asignó el indicador.';

commit;
