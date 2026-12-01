-- Bitácora — Seed del catálogo de Manada
-- 5 etapas del Adelanto Básico + Lobo Saltarín con desvinculación.
-- Es idempotente.

begin;

-- Etapa: Lobato o Lobezna
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'manada',
    'manada_lobato',
    'Lobato o Lobezna',
    'Etapa de vinculación a la Manada. Duración: 4 a 5 semanas.',
    1,
    false,
    null
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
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
  ('Nombre y Domicilio', 'Sabe escribir y leer correctamente su nombre completo, domicilio y…', 'Sabe escribir y leer correctamente su nombre completo, domicilio y número telefónico (si tiene alguno).', 'basico', 1, 1, 0),
  ('Nombre y Domicilio', 'Sabe cómo ubicar a un familiar en caso de emergencia', 'Sabe cómo ubicar a un familiar en caso de emergencia (teléfono, dirección, etc.).', 'basico', 2, 1, 0),
  ('Lema y Saludo', 'Dice el lema y sabe su significado.', 'Dice el lema y sabe su significado.', 'basico', 3, 2, 0),
  ('Lema y Saludo', 'Realiza el saludo, sabe su significado y lo practica.', 'Realiza el saludo, sabe su significado y lo practica.', 'basico', 4, 2, 0),
  ('Oración', 'Recita de memoria la Oración de la Manada y entiende su significado.', 'Recita de memoria la Oración de la Manada y entiende su significado.', 'basico', 5, 3, 0),
  ('Ley', 'Verbaliza la Ley de la Manada', 'Verbaliza la Ley de la Manada. Dice lo que hará para cumplirla.', 'basico', 6, 4, 0),
  ('Máximas', 'Verbaliza las Máximas de la Manada', 'Verbaliza las Máximas de la Manada. Dice lo que hará para cumplirla.', 'basico', 7, 5, 0),
  ('Historia de Mowgli', 'Conoce el capítulo «Los Hermanos de Mowgli» del *Libro de las…', 'Conoce el capítulo «Los Hermanos de Mowgli» del *Libro de las Tierras Vírgenes* y reconoce los principales personajes con sus características resaltantes.', 'basico', 8, 6, 0),
  ('Mis Dirigentes', 'Conoce el nombre de sus dirigentes, su caracterización y sabe cómo…', 'Conoce el nombre de sus dirigentes, su caracterización y sabe cómo localizarlos.', 'basico', 9, 7, 0),
  ('Uniforme', 'Porta el Uniforme Scout según lo establece el reglamento y conoce…', 'Porta el Uniforme Scout según lo establece el reglamento y conoce las insignias de la Manada.', 'basico', 10, 8, 0),
  ('Tótem', 'Elabora su cinta de Tótem con su nombre, del color de su seisena,…', 'Elabora su cinta de Tótem con su nombre, del color de su seisena, para colocarla en el mismo al momento de su Promesa.', 'basico', 11, 9, 0),
  ('Promesa', 'Verbaliza la Promesa de la Manada y conoce su significado.', 'Verbaliza la Promesa de la Manada y conoce su significado.', 'basico', 12, 10, 0),
  ('Gran Aullido', 'Sabe hacer el Gran Aullido y conoce su significado.', 'Sabe hacer el Gran Aullido y conoce su significado.', 'basico', 13, 11, 0)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

-- Etapa: Huella Fresca
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'manada',
    'manada_huella_fresca',
    'Huella Fresca',
    'Primera huella del Lobato o Lobezna. Duración: 12 meses.',
    2,
    false,
    null
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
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
  ('Raksha y Yo', 'Elabora un álbum donde describe con dibujos', 'Elabora un álbum donde describe con dibujos (usando lápiz, creyón, témpera, etc.) los cambios por los cuales ha pasado su cuerpo desde que nació hasta el momento.', 'basico', 1, 1, 0),
  ('Raksha y Yo', 'Demuestra a través de la práctica que conoce las reglas de higiene', 'Demuestra a través de la práctica que conoce las reglas de higiene: cepillarse los dientes, lavarse las manos antes de comer, bañarse diariamente, cambiarse de ropa interior.', 'basico', 2, 1, 0),
  ('Mang y los sentidos', 'Participa en por lo menos dos', 'Participa en por lo menos dos (2) juegos de cada uno de los cinco sentidos: vista, oído, olfato, gusto y tacto, distinguiendo correctamente dos de cada uno de estos estímulos.', 'basico', 3, 2, 0),
  ('Mi cubil', 'Llena una ficha con los siguientes datos', 'Llena una ficha con los siguientes datos: su lugar y fecha de nacimiento, nombre y dirección de sus padres.', 'basico', 4, 3, 0),
  ('Alrededor de mi cubil', 'Elabora un trabajo manual de los medios de transporte que conoce en', 'Elabora un trabajo manual de los medios de transporte que conoce en: plastilina, materiales de desecho, plegado de papel u otros.', 'basico', 5, 4, 0),
  ('Alrededor de mi cubil', 'Realiza un dibujo, pintura, collage, canción, relato o…', 'Realiza un dibujo, pintura, collage, canción, relato o representación de cómo divertirse cuidando el medio ambiente en cada una de las siguientes actividades:
Reuniones ordinarias.
Excursiones.
Acantonamientos.', 'basico', 6, 4, 0),
  ('Las Lecciones de Baloo', 'Representa mediante una dramatización cómo cumple con la Ley, las…', 'Representa mediante una dramatización cómo cumple con la Ley, las Máximas, la Promesa y la Buena Acción.', 'basico', 7, 5, 0),
  ('Las Lecciones de Baloo', 'Elabora una oración a su Dios.', 'Elabora una oración a su Dios.', 'basico', 8, 5, 0),
  ('Las Lecciones de Baloo', 'Realiza una Buena Acción diaria.', 'Realiza una Buena Acción diaria.', 'basico', 9, 5, 0),
  ('Entrenando con Bagheera', 'Rueda acostado por una ladera inclinada, un mínimo de 5 m, en…', 'Rueda acostado por una ladera inclinada, un mínimo de 5 m, en línea recta.', 'basico', 10, 6, 0),
  ('Entrenando con Bagheera', 'Hace la vuelta de carnero.', 'Hace la vuelta de carnero.', 'basico', 11, 6, 0),
  ('Entrenando con Bagheera', 'Participa en juegos de seguidillas tipo «Capitán Ordena» o «Simón…', 'Participa en juegos de seguidillas tipo «Capitán Ordena» o «Simón dice».', 'basico', 12, 6, 0),
  ('Entrenando con Bagheera', 'Utiliza uno o dos puntos de referencia diversos', 'Utiliza uno o dos puntos de referencia diversos (por dónde sale el sol, una montaña, una calle o avenida, un edificio, una casa, una urbanización, etc.) para ubicar su casa y su local de reunión.', 'basico', 13, 6, 0),
  ('Sugerencias de Kaa', 'Realiza pequeños depósitos en la alcancía de la Manada con el…', 'Realiza pequeños depósitos en la alcancía de la Manada con el propósito de obtener fondos y autofinanciar parte de los gastos de una actividad propuesta en la unidad.', 'basico', 14, 7, 0),
  ('Creando con Baloo y Bagheera', 'Pinta un mural', 'Pinta un mural (sobre una pared, un lienzo, un muro, papel, etc.) sin brochas ni pinceles, usando únicamente sus manos y pies.', 'basico', 15, 8, 0),
  ('Creando con Baloo y Bagheera', 'Realiza un trabajo manual de tema libre y de su propia creación,…', 'Realiza un trabajo manual de tema libre y de su propia creación, utilizando cualquiera de los siguientes medios de expresión: trabajo con papel y cartulina, modelado en arcilla, papel maché o material de desecho.', 'basico', 16, 8, 0),
  ('Hathi nos cuenta', 'Participa activamente en por lo menos tres', 'Participa activamente en por lo menos tres (3) ceremonias de Bandera durante las reuniones ordinarias del grupo.', 'basico', 17, 9, 0),
  ('Hathi nos cuenta', 'Conoce datos importantes del Escultismo y del Lobatismo.', 'Conoce datos importantes del Escultismo y del Lobatismo.', 'basico', 18, 9, 0),
  ('Hathi nos cuenta', 'Conoce datos importantes de la vida de Baden Powell.', 'Conoce datos importantes de la vida de Baden Powell.', 'basico', 19, 9, 0),
  ('Chil el Mensajero', 'Sabe y practica 3 canciones que se acompañen con movimientos del…', 'Sabe y practica 3 canciones que se acompañen con movimientos del cuerpo.', 'basico', 20, 10, 0),
  ('Chil el Mensajero', 'Describe una vivencia en secuencia mediante la elaboración de un…', 'Describe una vivencia en secuencia mediante la elaboración de un cuento, utilizando dibujos, recortes o fotografías.', 'basico', 21, 10, 0),
  ('Trae la noche en sus alas', 'Sabe leer un reloj digital.', 'Sabe leer un reloj digital.', 'basico', 22, 11, 0),
  ('Siempre lo Mejor', 'Ordena su morral y lo utiliza en actividades ordinarias,…', 'Ordena su morral y lo utiliza en actividades ordinarias, excursiones, paseos y acantonamientos.', 'basico', 23, 12, 0),
  ('Siempre lo Mejor', 'Asiste a las actividades de Manada con su equipo de «Siempre lo Mejor»', 'Asiste a las actividades de Manada con su equipo de «Siempre lo Mejor»: lápiz, papel, pañuelo y peine.', 'basico', 24, 12, 0)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

-- Etapa: Huella Alerta
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'manada',
    'manada_huella_alerta',
    'Huella Alerta',
    'Segunda huella del Lobato o Lobezna. Duración: 12 meses.',
    3,
    false,
    null
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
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
  ('Raksha y Yo', 'Practica por iniciativa propia las reglas de higiene en…', 'Practica por iniciativa propia las reglas de higiene en acantonamientos y se preocupa por su apariencia en las actividades de Manada: estar peinado, llevar la ropa bien acomodada (lavada y planchada) y tener las garras limpias.', 'basico', 1, 1, 0),
  ('Raksha y Yo', 'Conoce y practica lo referente a la limpieza de alimentos.', 'Conoce y practica lo referente a la limpieza de alimentos.', 'basico', 2, 1, 0),
  ('Los habitantes de mi cubil', 'Realiza un árbol genealógico y ubica a su familia en él', 'Realiza un árbol genealógico y ubica a su familia en él (mínimo de 3 generaciones: abuelos, padres y el niño o la niña, incluyendo a sus hermanos).', 'basico', 3, 2, 0),
  ('Las lecciones de Baloo', 'Crea una historieta ejemplificando una manera de cumplir con la…', 'Crea una historieta ejemplificando una manera de cumplir con la Ley y la Promesa.', 'basico', 4, 3, 0),
  ('Las lecciones de Baloo', 'Realiza un dibujo identificando a dónde va con su familia a…', 'Realiza un dibujo identificando a dónde va con su familia a visitar a Dios.', 'basico', 5, 3, 0),
  ('Las lecciones de Baloo', 'Elabora un calendario y ubica en él los períodos de clases,…', 'Elabora un calendario y ubica en él los períodos de clases, actividades con la Manada, vacaciones y otras fechas importantes como Año Nuevo, Navidad, fechas patrias, etc.', 'basico', 6, 3, 0),
  ('Las lecciones de Baloo', 'Elabora con materiales diversos un reloj de manecillas y ubica en…', 'Elabora con materiales diversos un reloj de manecillas y ubica en él la hora en que realiza diversas actividades (dormir, jugar, comer, estudiar, ayudar a sus padres, etc.).', 'basico', 7, 3, 0),
  ('Explorando con Bagheera', 'Reconoce e identifica en actividades', 'Reconoce e identifica en actividades (ordinarias, excursiones y acantonamientos) la flor, el ave y el árbol nacional.', 'basico', 8, 4, 0),
  ('Explorando con Bagheera', 'En excursiones, identifica y describe seis especies entre animales…', 'En excursiones, identifica y describe seis especies entre animales y plantas.', 'basico', 9, 4, 0),
  ('Explorando con Bagheera', 'Elabora un mapa de su comunidad y ubica en él su casa y su local.', 'Elabora un mapa de su comunidad y ubica en él su casa y su local.', 'basico', 10, 4, 0),
  ('Explorando con Bagheera', 'Conoce y ubica los establecimientos cercanos a su casa y/o local', 'Conoce y ubica los establecimientos cercanos a su casa y/o local (por ejemplo: farmacia, abastos, policía, bomberos, defensa civil, correo, alcaldía, etc.).', 'basico', 11, 4, 0),
  ('Explorando con Bagheera', 'Sabe qué hacer en caso de que se extravíe cerca de su casa, en…', 'Sabe qué hacer en caso de que se extravíe cerca de su casa, en excursiones y/o paseos.', 'basico', 12, 4, 0),
  ('Explorando con Bagheera', 'Realiza lo siguiente', 'Realiza lo siguiente (2 de ellas):
Salto largo (no menos de 1 m).
Equilibrio en tablón (a poca altura del piso y no menos de 5 m de largo).
Salto en un pie (no menos de 10 m).
Salto de la cuerda (no menos de 3 minutos seguidos).', 'basico', 13, 4, 0),
  ('Hathi nos cuenta', 'Sabe cómo izar o arriar una bandera en un asta, o desplegarla en…', 'Sabe cómo izar o arriar una bandera en un asta, o desplegarla en una ventana o balcón.', 'basico', 14, 5, 0),
  ('Hathi nos cuenta', 'Continúa participando activamente en las ceremonias de Bandera del…', 'Continúa participando activamente en las ceremonias de Bandera del Grupo Scout.', 'basico', 15, 5, 0),
  ('El pueblo libre del Seonee', 'Conoce la historia de su Grupo y Manada.', 'Conoce la historia de su Grupo y Manada.', 'basico', 16, 6, 0),
  ('El lenguaje de la selva', 'Construye un segmento de ciudad a escala con calles, avenidas,…', 'Construye un segmento de ciudad a escala con calles, avenidas, señales, etc., y participa en un simulacro de una jornada de tránsito.', 'basico', 17, 7, 0),
  ('Creando con Baloo y Bagheera', 'Elabora un objeto utilitario escogido libremente.', 'Elabora un objeto utilitario escogido libremente.', 'basico', 18, 8, 0),
  ('Distinguiendo con Mang', 'Participa en juegos de los sentidos, distinguiendo correctamente', 'Participa en juegos de los sentidos, distinguiendo correctamente (entre no menos de 4 por tipo) sabores, olores, texturas, sonidos y formas, expresando cuáles son los elementos utilizados y sus propiedades básicas (salado, dulce, frío, rugoso, amargo, caliente, etc.).', 'basico', 19, 9, 0),
  ('Distinguiendo con Mang', 'Describe, por medio de uno de los siguientes medios —pintura,…', 'Describe, por medio de uno de los siguientes medios —pintura, collage, representación, canción o relato—, las diferencias entre su cuerpo y el de otros.', 'basico', 20, 9, 0),
  ('El Correo de la selva', 'Expresa verbalmente o gestualmente', 'Expresa verbalmente o gestualmente (mímica, por ejemplo) una vivencia, exponiendo los hechos en secuencia.', 'basico', 21, 10, 0),
  ('El Correo de la selva', 'Sabe y practica un mínimo de 3 canciones que se acompañen con…', 'Sabe y practica un mínimo de 3 canciones que se acompañen con movimientos de las manos.', 'basico', 22, 10, 0),
  ('Siempre lo Mejor', 'Incluye dentro de su morral un equipo elemental de costura y…', 'Incluye dentro de su morral un equipo elemental de costura y demuestra que sabe usarlo cosiendo un botón, reparando una perforación en una tela y/o zurciendo una media.', 'basico', 23, 11, 0),
  ('El tesoro de Nag', 'Se plantea la meta de comprarse algo en un período de tiempo…', 'Se plantea la meta de comprarse algo en un período de tiempo determinado y ahorra para obtenerlo, apartando de su mesada, haciendo pequeños encargos y/o recolectando y luego vendiendo material reciclable.', 'basico', 24, 12, 0),
  ('El tesoro de Nag', 'Entiende como una forma de ahorro el cuidado de sus libros, ropa,…', 'Entiende como una forma de ahorro el cuidado de sus libros, ropa, zapatos, etc., y está en capacidad de donar a alguna institución aquellos que estén en buen estado.', 'basico', 25, 12, 0)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

-- Etapa: Huella Ágil
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'manada',
    'manada_huella_agil',
    'Huella Ágil',
    'Tercera huella del Lobato o Lobezna. Duración: 8 meses.',
    4,
    false,
    null
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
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
  ('Raksha y Yo', 'Utiliza durante las actividades las normas del buen hablante y…', 'Utiliza durante las actividades las normas del buen hablante y buen oyente.', 'basico', 1, 1, 0),
  ('Raksha y Yo', 'Mantiene un comportamiento adecuado en la mesa y hace uso de las…', 'Mantiene un comportamiento adecuado en la mesa y hace uso de las normas de cortesía.', 'basico', 2, 1, 0),
  ('Raksha y Yo', 'Mantiene una postura adecuada al sentarse, caminar y levantar peso.', 'Mantiene una postura adecuada al sentarse, caminar y levantar peso.', 'basico', 3, 1, 0),
  ('Las lecciones de Baloo', 'Ejemplifica formas en que aplica la Ley de la Manada en su vida…', 'Ejemplifica formas en que aplica la Ley de la Manada en su vida diaria, a través de uno de los siguientes medios: pintura, collage, representación, canción o relato.', 'basico', 4, 2, 0),
  ('Las lecciones de Baloo', 'Elabora un horario de sus actividades diarias.', 'Elabora un horario de sus actividades diarias.', 'basico', 5, 2, 0),
  ('Las enseñanzas de Bagheera', 'Dibuja un mapa de su Estado y ubica su ciudad en él.', 'Dibuja un mapa de su Estado y ubica su ciudad en él.', 'basico', 6, 3, 0),
  ('Las enseñanzas de Bagheera', 'Demuestra que sabe usar un teléfono público.', 'Demuestra que sabe usar un teléfono público.', 'basico', 7, 3, 0),
  ('Las enseñanzas de Bagheera', 'Hace el rizo plano y el ballestrinque, y conoce su utilidad.', 'Hace el rizo plano y el ballestrinque, y conoce su utilidad.', 'basico', 8, 3, 0),
  ('Las enseñanzas de Bagheera', 'Realiza una carrera llevando un testigo, sabe saltar la cuerda, el…', 'Realiza una carrera llevando un testigo, sabe saltar la cuerda, el salto del burro y sabe driblar una pelota con los pies o las manos (2 de estas).', 'basico', 9, 3, 0),
  ('Hathi nos cuenta', 'Conoce y elabora el plato típico nacional y 2 platos típicos de su…', 'Conoce y elabora el plato típico nacional y 2 platos típicos de su región.', 'basico', 10, 4, 0),
  ('Hathi nos cuenta', 'Sabe doblar la Bandera Nacional y la Bandera de su Grupo.', 'Sabe doblar la Bandera Nacional y la Bandera de su Grupo.', 'basico', 11, 4, 0),
  ('Hathi nos cuenta', 'Continúa participando en ceremonias de Bandera.', 'Continúa participando en ceremonias de Bandera.', 'basico', 12, 4, 0),
  ('Hathi nos cuenta', 'Representa un baile o canción tradicional venezolano.', 'Representa un baile o canción tradicional venezolano.', 'basico', 13, 4, 0),
  ('Jugando con Baloo', 'Practica algunos juegos tradicionales venezolanos entre', 'Practica algunos juegos tradicionales venezolanos entre: perinola, yoyo, gurrufío, trompo, metras, carruchas, chapitas, papagayo, la ere, el escondite, cero-contra-por-cero, policía y ladrón, palmaditas, palito mantequillero, el gato y el ratón.', 'basico', 14, 5, 0),
  ('Paseando por la Selva', 'Usa adecuadamente el transporte público para trasladarse durante…', 'Usa adecuadamente el transporte público para trasladarse durante paseos, visitas, excursiones y acantonamientos.', 'basico', 15, 6, 0),
  ('Paseando por la Selva', 'Representa cómo actuar en caso de tener que llamar a la policía, a…', 'Representa cómo actuar en caso de tener que llamar a la policía, a los bomberos, etc.', 'basico', 16, 6, 0),
  ('Hermano Gris aconseja', 'Se hace cargo de un animal, planta o colonia de insectos de su…', 'Se hace cargo de un animal, planta o colonia de insectos de su escuela, edificio, casa o comunidad durante por lo menos un (1) mes, prestándole los cuidados necesarios para que crezcan sanos.', 'basico', 17, 7, 0),
  ('Trabajando como el pueblo diminuto', 'Participa junto a la Manada en un servicio al local del Grupo,…', 'Participa junto a la Manada en un servicio al local del Grupo, para contribuir al mantenimiento y buen uso de los equipos.', 'basico', 18, 8, 0),
  ('Siempre lo Mejor', 'Incluye en su morral un equipo básico de primeros auxilios,…', 'Incluye en su morral un equipo básico de primeros auxilios, conociendo su uso para atender heridas simples (pequeñas cortadas, raspaduras, quemaduras leves), picaduras y torceduras; y lo lleva a actividades ordinarias, excursiones y acantonamientos.', 'basico', 19, 9, 0),
  ('Siempre lo Mejor', 'Elabora una lista de teléfonos de emergencia y sabe cuándo y cómo…', 'Elabora una lista de teléfonos de emergencia y sabe cuándo y cómo recurrir a los diferentes organismos de socorro.', 'basico', 20, 9, 0),
  ('Economía con Nag', 'Demuestra, contra dos facturas sucesivas de luz, teléfono o agua', 'Demuestra, contra dos facturas sucesivas de luz, teléfono o agua (de un mes al otro), que ayudó a disminuir los gastos de servicios de su casa y/o local limitando su uso, y explica cómo lo logró.', 'basico', 21, 10, 0)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

-- Etapa: Huella Libre
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'manada',
    'manada_huella_libre',
    'Huella Libre',
    'Última huella del Lobato o Lobezna. Duración: 8 meses.',
    5,
    false,
    null
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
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
  ('Enseñando el lenguaje de la selva', 'Se hace cargo de un Lobezna o Lobato menor que él en un transporte…', 'Se hace cargo de un Lobezna o Lobato menor que él en un transporte público.', 'basico', 1, 1, 0),
  ('Aplicando lo aprendido con Bagheera', 'Elabora una brújula marcando en ella los cuatro puntos cardinales…', 'Elabora una brújula marcando en ella los cuatro puntos cardinales y la usa para ubicar su casa, su local, etc.', 'basico', 2, 2, 0),
  ('Aplicando lo aprendido con Bagheera', 'Hace la Vuelta de Escota y el As de Guía, y conoce su utilidad.', 'Hace la Vuelta de Escota y el As de Guía, y conoce su utilidad.', 'basico', 3, 2, 0),
  ('Aplicando lo aprendido con Bagheera', 'Realiza lo siguiente', 'Realiza lo siguiente (2 de estas):
Lanza una pelota pequeña a 7 m de distancia y le acierta a un espacio no mayor de 1 metro cuadrado.
Atrapa una pelota de béisbol a 10 m de distancia.
Realiza una carrera con obstáculos no menor de 50 m.
Demuestra su plasticidad con elementos tales como cintas, mazos o bolas.
Realiza una serie de ejercicios de gimnasia por un mínimo de 5 minutos.', 'basico', 4, 2, 0),
  ('Costumbres de la Selva', 'Representa de qué forma se identifica con su país a través de un…', 'Representa de qué forma se identifica con su país a través de un baile, tradición, ropas o canciones.', 'basico', 5, 3, 0),
  ('Trabajando como el pueblo diminuto', 'Participa en un proyecto con la Manada donde plantea cómo mejorar…', 'Participa en un proyecto con la Manada donde plantea cómo mejorar el ambiente natural de un lugar específico (local de reunión, parque, escuela, etc.) mediante actividades de reforestación, elaboración de carteles y otras.', 'basico', 6, 4, 0),
  ('Trabajando como el pueblo diminuto', 'Participa junto a la Manada en un servicio a su comunidad', 'Participa junto a la Manada en un servicio a su comunidad (pintado de paredes, jornadas de la asociación de vecinos, etc.).', 'basico', 7, 4, 0),
  ('Siempre lo Mejor', 'Demuestra con la práctica el uso del equipo «Siempre lo Mejor» y…', 'Demuestra con la práctica el uso del equipo «Siempre lo Mejor» y ayuda a los más pequeños a crear uno.', 'basico', 8, 5, 0),
  ('Curando a Wontolla', 'Demuestra que conoce el tratamiento de primeros auxilios para…', 'Demuestra que conoce el tratamiento de primeros auxilios para hemorragias nasales, vendaje de muñeca y cabestrillo.', 'basico', 9, 6, 0),
  ('En la noche cuando la luna', 'Pernocta en carpa en compañía de los Viejos Lobos durante una…', 'Pernocta en carpa en compañía de los Viejos Lobos durante una noche, sugiere un menú balanceado y ayuda a preparar una de las comidas.', 'basico', 10, 7, 0),
  ('En la noche cuando la luna', 'Hace una fogata y sabe encenderla, mantenerla y apagarla…', 'Hace una fogata y sabe encenderla, mantenerla y apagarla correctamente.', 'basico', 11, 7, 0)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

-- Etapa: Lobo Saltarín
with etapa as (
  insert into public.etapas (rama, codigo, nombre, descripcion, orden, es_maxima_insignia, insignia_asset)
  values (
    'manada',
    'manada_lobo_saltarin',
    'Lobo Saltarín',
    'Máxima insignia de la Manada. Incluye la desvinculación hacia Tropa. Duración: 6 meses máximo.',
    6,
    true,
    null
  )
  on conflict (rama, codigo) do update set
    nombre = excluded.nombre,
    descripcion = excluded.descripcion,
    orden = excluded.orden,
    es_maxima_insignia = excluded.es_maxima_insignia,
    insignia_asset = excluded.insignia_asset
  returning id
)
insert into public.pruebas (etapa_id, grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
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
  ('Reflexiones con KAA', 'Entiende y expresa lo bueno y lo malo que tiene su país, y propone…', 'Entiende y expresa lo bueno y lo malo que tiene su país, y propone soluciones a algún problema de su comunidad.', 'basico', 1, 1, 0),
  ('Reflexiones con KAA', 'Demuestra mediante acciones que es capaz de administrar su dinero…', 'Demuestra mediante acciones que es capaz de administrar su dinero en forma adecuada y conoce la importancia de no malgastarlo.', 'basico', 2, 1, 0),
  ('Mirando Hacia los Bosques', 'Investiga acerca de los valores Scouts y los compara con los de la…', 'Investiga acerca de los valores Scouts y los compara con los de la Manada.', 'basico', 3, 2, 0),
  ('Mirando Hacia los Bosques', 'Ayuda a un Lobato o Lobezna a pasar pruebas que él o ella domina.', 'Ayuda a un Lobato o Lobezna a pasar pruebas que él o ella domina.', 'basico', 4, 2, 0),
  ('Desvinculación — Paso a Tropa', 'Participa en cuatro', 'Participa en cuatro (4) actividades de la Tropa, interactuando cada semana con una patrulla diferente.', 'basico', 5, 3, 0),
  ('Desvinculación — Paso a Tropa', 'Conoce las pruebas de la etapa de «Aventurero» asesorado por un…', 'Conoce las pruebas de la etapa de «Aventurero» asesorado por un miembro de la Tropa.', 'basico', 6, 3, 0)
) as v(grupo, nombre, descripcion, tipo, orden, grupo_orden, grupo_minimo)
on conflict (etapa_id, orden) do update set
  grupo = excluded.grupo,
  nombre = excluded.nombre,
  descripcion = excluded.descripcion,
  tipo = excluded.tipo,
  grupo_orden = excluded.grupo_orden,
  grupo_minimo = excluded.grupo_minimo;

commit;
