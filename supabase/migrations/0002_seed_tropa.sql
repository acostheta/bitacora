-- Bitácora — Seed del catálogo de Tropa
-- Solo se siembra Tropa en esta iteración.
-- Es idempotente: se puede ejecutar varias veces.

begin;

insert into public.subgrupos (nombre, tipo, rama)
select 'Patrulla Águila', 'patrulla', 'tropa'
where not exists (
  select 1
  from public.subgrupos
  where nombre = 'Patrulla Águila'
    and rama = 'tropa'
);

-- Etapa: Aventurero
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'tropa',
    'tropa_aventurero',
    'Aventurero',
    'Etapa de vinculación a la Tropa. Duración estimada: 4 a 8 semanas.',
    1,
    false,
    'assets/insignias/tropa/aventurero.jpeg'
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden
from etapa
cross join (values
  ('Pruebas de la etapa', 'Ley, Principios y Promesa', 'Verbalizar la Ley Scout, los Principios, las Virtudes, la Promesa, el Lema y la Oración Scout. En grupo de personas, indicar qué entiende por cada uno de estos valores.', 'basico', 1, 1),
  ('Pruebas de la etapa', 'Uniforme Scout', 'Describir cada una de las partes del uniforme Scout y la razón de ser de su inclusión. Verbalizar lo que se espera de él al ser portador del uniforme.', 'basico', 2, 1),
  ('Pruebas de la etapa', 'Firma y Tótem de Patrulla', 'Hacer la Firma Scout, poder identificar a otros a través del Tótem de Patrulla y conocer los otros componentes del Espíritu de Patrulla que aplicará.', 'basico', 3, 1),
  ('Pruebas de la etapa', 'Señales y rastro', 'Conocer las señales de pistas básicas y las reglas para su utilización; poder dejar y seguir un rastro de por lo menos 1 km.', 'basico', 4, 1),
  ('Pruebas de la etapa', 'Morral y excursión', 'Preparar su morral para realizar excursiones de larga caminata y participar en actividades de este tipo con la Patrulla o Tropa.', 'basico', 5, 1),
  ('Pruebas de la etapa', 'Flor de Lis', 'Conocer el significado de la Flor de Lis Mundial y la Nacional.', 'basico', 6, 1),
  ('Pruebas de la etapa', 'Saludos y señales', 'Conocer los saludos y señales de uso común en los Scouts, así como su significado.', 'basico', 7, 1),
  ('Pruebas de la etapa', 'Historia del Escultismo', 'Conocer la historia del Escultismo. Poder señalar acontecimientos importantes de ese proceso, tanto nacional como internacionalmente, y razonar la importancia de los mismos.', 'basico', 8, 1),
  ('Pruebas de la etapa', 'Solicitud de Promesa', 'Solicitar la celebración de su Promesa a su Patrulla.', 'basico', 9, 1)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  orden = excluded.orden,
  grupo_orden = excluded.grupo_orden;

-- Etapa: Explorador
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'tropa',
    'tropa_explorador',
    'Explorador',
    'Etapa de adquisición de técnicas y herramientas para explorar la vida al aire libre. Duración estimada: 2 años.',
    2,
    false,
    'assets/insignias/tropa/explorador.jpeg'
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden
from etapa
cross join (values
  ('Nudos y Amarres', 'Nudos básicos', 'Realizar y conocer la aplicación de los siguientes nudos: Rizo Plano, Vuelta Escota, Leñador, Ballestrinque, As de Guía, Cote Doble, Amarre Diagonal, Amarre Cuadrado, Amarre en Ocho o Redondo.', 'basico', 1, 1),
  ('Nudos y Amarres', 'Rincón de Patrulla', 'Conocer y hacer las construcciones básicas de un rincón de Patrulla: cocina de altar, mesa con asientos, herramentero y leñero.', 'basico', 2, 1),
  ('Nudos y Amarres', 'Refugio de Patrulla', 'Diseño y elaboración de un refugio para toda la Patrulla.', 'opcional', 3, 1),
  ('Nudos y Amarres', 'Veinte astucias', 'Elaborar 20 astucias en campamento y demostrar su utilidad.', 'opcional', 4, 1),
  ('Nudos y Amarres', 'Asta de bandera', 'Durante un campamento, construir un asta para una bandera.', 'opcional', 5, 1),
  ('Fuego y Cocina', 'Leña y fogatas', 'Identificar, clasificar y conservar la leña para fogatas en los climas característicos de su región.', 'basico', 6, 2),
  ('Fuego y Cocina', 'Tipos de fuego', 'Hacer y mantener un fuego de pirámide, túnel y trampero.', 'basico', 7, 2),
  ('Fuego y Cocina', 'Terreno para fogatas', 'Limpiar y escoger el terreno para fogatas.', 'basico', 8, 2),
  ('Fuego y Cocina', 'Prevención de incendios', 'Conocer las técnicas para prevenir incendios.', 'basico', 9, 2),
  ('Fuego y Cocina', 'Apagar una fogata', 'Apagar correctamente una fogata.', 'basico', 10, 2),
  ('Fuego y Cocina', 'Comidas básicas', 'Preparar comidas básicas en campamento como: pasta, arroz, carne, perico, plátanos, sopa y vegetales.', 'basico', 11, 2),
  ('Fuego y Cocina', 'Menú balanceado', 'Elaborar un menú balanceado para un campamento mínimo de tres días.', 'opcional', 12, 2),
  ('Fuego y Cocina', 'Implementos de cocina', 'Elaborar con recursos de la naturaleza implementos de cocina tales como platos, vasos y cubiertos.', 'opcional', 13, 2),
  ('Equipo y Herramienta', 'Terreno y carpa', 'Escoger adecuadamente y limpiar el terreno para instalar una carpa.', 'basico', 14, 3),
  ('Equipo y Herramienta', 'Seguridad con herramientas', 'Conocer las reglas de seguridad para el manejo de herramientas (navaja, cuchillo, machete, tronzador, hachuela, pico, chicora) y mantenerlas en buen estado.', 'basico', 15, 3),
  ('Equipo y Herramienta', 'Equipo de Patrulla', 'Administrar y mantener el equipo de Patrulla convenientemente, garantizando su uso apropiado.', 'basico', 16, 3),
  ('Equipo y Herramienta', 'Cajón o talega', 'Construir un cajón o talega de Patrulla.', 'opcional', 17, 3),
  ('Equipo y Herramienta', 'Impermeabilizar toldo', 'Saber impermeabilizar un toldo.', 'opcional', 18, 3),
  ('Orientación y Exploración', 'Rosa de los vientos', 'Identificar los puntos cardinales, laterales y colaterales de la rosa de los vientos.', 'basico', 19, 4),
  ('Orientación y Exploración', 'Brújula', 'Orientarse utilizando la brújula.', 'basico', 20, 4),
  ('Orientación y Exploración', 'Planos y mapas', 'Leer planos y mapas geopolíticos.', 'basico', 21, 4),
  ('Orientación y Exploración', 'Libreta y croquis', 'Preparar una libreta de campo siguiendo una ruta y preparar el croquis de ruta.', 'basico', 22, 4),
  ('Orientación y Exploración', 'Excursión con pernocta', 'Preparar una excursión con pernocta donde participe su Patrulla. Elaborar la libreta de campo, el mapa de la ruta seguida y el croquis del área en que acampó.', 'basico', 23, 4),
  ('Orientación y Exploración', 'Norte por constelaciones', 'Ubicar el Norte guiándose por las constelaciones (al menos dos).', 'basico', 24, 4),
  ('Orientación y Exploración', 'Cálculo de áreas', 'Calcular áreas, alturas y distancias utilizando métodos de estimación.', 'basico', 25, 4),
  ('Orientación y Exploración', 'Constelaciones', 'Conocer por lo menos diez (10) constelaciones visibles desde su región.', 'opcional', 26, 4),
  ('Orientación y Exploración', 'Mapa estelar', 'Saber leer y utilizar un mapa estelar, ubicando las constelaciones antes descritas.', 'opcional', 27, 4),
  ('Orientación y Exploración', 'Períodos de constelaciones', 'Conocer los períodos en que se observan las constelaciones antes mencionadas y las razones de ello.', 'opcional', 28, 4),
  ('Primeros Auxilios', 'Botiquín de Patrulla', 'Dotar y mantener un equipo completo de primeros auxilios de Patrulla.', 'basico', 29, 5),
  ('Primeros Auxilios', 'Signos vitales', 'Conocer cómo se hace y tomar los signos vitales (frecuencia respiratoria, tensión arterial, temperatura, reflejo pupilar y pulso), considerando los valores normales y qué hacer en caso de shock.', 'basico', 30, 5),
  ('Primeros Auxilios', 'Heridas y quemaduras', 'Saber qué hacer en caso de excoriaciones, heridas, quemaduras y picaduras de insectos.', 'basico', 31, 5),
  ('Primeros Auxilios', 'Vendajes', 'Saber hacer los siguientes vendajes y demostrar su uso: mano, pie, rodilla, cabestrillo, cabeza y clavícula.', 'basico', 32, 5),
  ('Primeros Auxilios', 'Camillas', 'Identificar y realizar diferentes tipos de camillas para el traslado de heridos.', 'basico', 33, 5),
  ('Primeros Auxilios', 'Asistencia psicológica', 'Saber prestar asistencia psicológica en caso de emergencias.', 'opcional', 34, 5),
  ('Comunicaciones', 'Semáforo', 'Conocer el abecedario y los signos convencionales en semáforo. Transmitir y recibir por lo menos ocho palabras por minuto.', 'basico', 35, 6),
  ('Comunicaciones', 'Banderolas', 'Preparar un juego de banderolas de acuerdo con las normas internacionales.', 'basico', 36, 6),
  ('Comunicaciones', 'Cadena de comunicación', 'Integrarse y mantener la cadena de comunicación (que puede usarse en emergencias) para tu Tropa.', 'basico', 37, 6),
  ('Comunicaciones', 'Cadena comunitaria', 'Crear o participar en una cadena de comunicación (con la comunidad, edificio, instituciones, zona rural, etc.) en caso de emergencia, utilizando el mejor medio a su alcance (Internet, radioaficionados, telégrafo, zumbador u otro medio).', 'opcional', 38, 6),
  ('Comunicaciones', 'Visita a un medio', 'Visitar junto con tu Patrulla un medio de comunicación de la comunidad donde vives.', 'opcional', 39, 6),
  ('Comunicaciones', 'Claves y códigos', 'Crear claves y códigos secretos.', 'opcional', 40, 6),
  ('Seguridad', 'Accidentes en el hogar', 'Conocer las normas para prevenir accidentes en el hogar.', 'basico', 41, 7),
  ('Seguridad', 'Inventario de riesgos', 'Realizar un inventario en tu casa y en el local de grupo de los objetos o situaciones que puedan generar accidentes, e incentivar acciones para mejorarlos.', 'basico', 42, 7),
  ('Seguridad', 'Teléfonos de emergencia', 'Elaborar una lista con los datos personales y teléfonos de emergencia: policías, hospitales, bomberos, G.N., centros asistenciales, grupos de rescate, etc.', 'basico', 43, 7),
  ('Seguridad', 'Emergencias y desastres', 'Saber qué hacer en caso de corto circuito, incendios, fugas de gas y desastres naturales frecuentes en tu zona.', 'basico', 44, 7),
  ('Seguridad', 'Inventario comunitario', 'Realizar un inventario en tu comunidad, edificio o colegio de los objetos o situaciones que pueden generar accidentes, e incentivar acciones para mejorarlo.', 'opcional', 45, 7),
  ('Espiritualidad', 'Ley y Promesa diaria', 'Practicar la Ley y la Promesa Scout en tu vida diaria.', 'basico', 46, 8),
  ('Espiritualidad', 'Servicio de un día', 'Participar en un servicio de un día que puede ser en tu colegio, comunidad o local de grupo.', 'basico', 47, 8),
  ('Espiritualidad', 'Buena acción diaria', 'Practicar la buena acción diaria.', 'basico', 48, 8),
  ('Espiritualidad', 'Ceremonias religiosas', 'Participar activamente en las ceremonias o celebraciones de la religión a la que perteneces.', 'opcional', 49, 8)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  orden = excluded.orden,
  grupo_orden = excluded.grupo_orden;

-- Etapa: Pionero
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'tropa',
    'tropa_pionero',
    'Pionero',
    'Etapa de dominio de técnicas, liderazgo y toma de decisiones. Duración estimada: 16 meses.',
    3,
    false,
    'assets/insignias/tropa/pionero.jpeg'
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden)
select
  etapa.id,
  v.grupo,
  v.nombre,
  v.descripcion,
  v.tipo::public.tipo_prueba,
  v.orden,
  v.grupo_orden
from etapa
cross join (values
  ('Nudos y Amarres', 'Nudos avanzados', 'Realizar los siguientes nudos y conocer su aplicación: Presilla de alondra, Fugitivo, Pescador, Margarita, Arrastre, Cosechero, Silla de bombero, Eslinga de andamio y de barril, refuerzo de cabo.', 'basico', 1, 1),
  ('Nudos y Amarres', 'Construcciones', 'Diseñar y elaborar alguna de las siguientes construcciones: torre de observación (mínimo cuatro metros), puente mono (mínimo ocho metros), puente vara (mínimo diez metros), teleférico (con caída mínima de 15 metros), cabaña en un árbol o balsa para toda la Patrulla.', 'opcional', 2, 1),
  ('Fuego y Cocina', 'Fuegos avanzados', 'Elaborar fuego de Polinesio, Consejo y Reflector.', 'basico', 3, 2),
  ('Fuego y Cocina', 'Platos primitivos', 'Preparar alguno de estos platos de comida primitiva: pan de cazador, kabob, arroz al bambú, papa o plátano asado, carne a la piedra, carne a la naranja u otros.', 'basico', 4, 2),
  ('Fuego y Cocina', 'Horno de campamento', 'Preparar una comida en campamento en un horno hecho por ti.', 'basico', 5, 2),
  ('Fuego y Cocina', 'Carbón', 'Elaborar carbón.', 'opcional', 6, 2),
  ('Fuego y Cocina', 'Curso de cocina', 'Participar en un curso de cocina.', 'opcional', 7, 2),
  ('Fuego y Cocina', 'Comida regional', 'Preparar en campamento una comida completa típica de tu región.', 'opcional', 8, 2),
  ('Fuego y Cocina', 'Postres de campamento', 'Preparar en campamento alguno de los siguientes platos: pabellón con baranda, pasticho, torta, arroz con leche o albóndigas.', 'opcional', 9, 2),
  ('Equipo y Herramienta', 'Herramientas y equipos', 'Utilizar y mantener el hacha de leñador, poleas, chicoras, cuerdas, mecates, lámparas de gas, kerosene, gasolina o alcohol.', 'basico', 10, 3),
  ('Equipo y Herramienta', 'Reparación de equipo', 'Reparar algún equipo de tu Patrulla que esté en mal estado.', 'basico', 11, 3),
  ('Equipo y Herramienta', 'Confección de equipo', 'Realizar dos de las siguientes opciones: confeccionar una carpa, un morral, un toldo o un saco de dormir; u organizar una actividad con tu Patrulla para recoger fondos destinados a mejorar el equipo.', 'opcional', 12, 3),
  ('Comunicaciones', 'Semáforo 15 ppm', 'Transmitir y recibir quince palabras por minuto en semáforo.', 'basico', 13, 4),
  ('Comunicaciones', 'Morse 10 ppm', 'Conocer el abecedario y los signos convencionales para transmitir morse y estar en capacidad de transmitir y recibir 10 palabras por minuto.', 'basico', 14, 4),
  ('Comunicaciones', 'Aparato de morse', 'Construir un aparato de transmisión en morse.', 'basico', 15, 4),
  ('Comunicaciones', 'Comunicación alternativa', 'Conocer y poder comunicarse a través de una de estas opciones: Internet; radios de transmisión de 11, 2 o 40 metros; medios audiovisuales; sistema Braille; sistema de comunicación para sordomudos; escribir, leer y hablar otro idioma; o mantener correspondencia escrita constante con un Scout de otro país.', 'opcional', 16, 4),
  ('Seguridad', 'Exposición sobre drogas y SIDA', 'Organizar y realizar, con apoyo de alguna institución o un sinodal, una exposición sobre el uso indebido de drogas o sobre el SIDA, en tu grupo Scout, colegio o comunidad.', 'basico', 17, 5),
  ('Seguridad', 'Derechos de la niñez', 'Conocer «Los derechos de los niños, niñas y jóvenes» y poder verbalizarlos indicando su alcance.', 'basico', 18, 5),
  ('Seguridad', 'Propuestas inadecuadas', 'Discutir con tu Patrulla y algún adulto de tu confianza sobre cómo actuar en caso de propuestas inadecuadas por parte de otras personas.', 'basico', 19, 5),
  ('Seguridad', 'Campañas sociales', 'Participar en campañas dirigidas por alguna institución pública donde actúe en función de la causa social que, según su opinión, merezca su esfuerzo y trabajo.', 'opcional', 20, 5),
  ('Seguridad', 'Defensa personal', 'Dominar lo básico de alguna técnica de defensa personal.', 'opcional', 21, 5),
  ('Seguridad', 'Salvamento en playa', 'Realizar el programa de Salvamento en la playa.', 'opcional', 22, 5),
  ('Espiritualidad', 'Ley y Promesa diaria', 'Practicar la Ley y la Promesa Scout en tu vida diaria.', 'basico', 23, 6),
  ('Espiritualidad', 'Servicio de dos días', 'Planificar y participar en un servicio de dos días que puede ser en tu colegio, comunidad o local de grupo.', 'basico', 24, 6),
  ('Espiritualidad', 'Buena acción diaria', 'Practicar la buena acción.', 'basico', 25, 6),
  ('Espiritualidad', 'Discusión de Promesa y Ley', 'Preparar una discusión de Promesa y Ley con tu Patrulla; puedes invitar a otras personas que puedan aportar a la discusión (Scout o no).', 'opcional', 26, 6),
  ('Orientación y Exploración', 'Orientación natural', 'Poder orientarse por medios naturales.', 'basico', 27, 7),
  ('Orientación y Exploración', 'Mapas topográficos', 'Interpretar un mapa con curvas de nivel, distancias y signos topográficos.', 'basico', 28, 7),
  ('Orientación y Exploración', 'Excursión con pernocta', 'Preparar y realizar, junto con otra persona (preferentemente otro Scout), una excursión con pernocta asesorado por tu Jefe de Tropa, tomando las medidas de seguridad apropiadas que garanticen tu integridad personal. Exponer los resultados a tu Patrulla o Tropa.', 'basico', 29, 7),
  ('Orientación y Exploración', 'Actividades de aventura', 'Practicar alguna de las siguientes actividades: escalada en roca, montañismo, andinismo, submarinismo, canotaje, espeleología, manejo de embarcaciones fluviales y marítimas, o deportes de playa (surf, windsurf, bodyboard, skimboard).', 'opcional', 30, 7),
  ('Orientación y Exploración', 'Cursos de naturaleza', 'Realizar uno de los siguientes cursos: ofidiología, ornitología, zoología, botánica, rapel o cocina de campamento.', 'opcional', 31, 7),
  ('Primeros Auxilios', 'Fracturas', 'Identificar los diferentes tipos de fracturas y saber qué hacer en cada caso.', 'basico', 32, 8),
  ('Primeros Auxilios', 'Traslado de heridos', 'Conocer los diferentes métodos para el traslado de heridos.', 'basico', 33, 8),
  ('Primeros Auxilios', 'Mordeduras', 'Saber socorrer a una persona con mordedura de serpiente o de animales rabiosos.', 'basico', 34, 8),
  ('Primeros Auxilios', 'Picaduras ponzoñosas', 'Saber tratar picaduras de animales ponzoñosos.', 'basico', 35, 8),
  ('Primeros Auxilios', 'Asfixia y respiración', 'Conocer las técnicas para atender los casos de asfixia mecánica y saber aplicar respiración boca a boca.', 'basico', 36, 8),
  ('Primeros Auxilios', 'Epilepsia y corazón', 'Saber cómo actuar en caso de ataque de epilepsia, ataque al corazón y crisis nerviosa.', 'basico', 37, 8),
  ('Primeros Auxilios', 'Cursos de primeros auxilios', 'Realizar los siguientes cursos dictados por instituciones especializadas: primeros auxilios y rescate y salvamento.', 'opcional', 38, 8)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  orden = excluded.orden,
  grupo_orden = excluded.grupo_orden;

commit;
