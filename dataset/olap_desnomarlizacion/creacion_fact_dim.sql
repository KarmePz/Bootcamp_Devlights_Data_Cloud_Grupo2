CREATE SCHEMA IF NOT EXISTS olap_encuesta;
DROP SCHEMA IF EXISTS olap_encuesta CASCADE;

-- creacion de vista
CREATE VIEW olap_encuesta.v_encuestado_base AS
SELECT
    e.id AS id_encuestado,
    e.periodo_id,
    e.puesto,
    e.seniority,
    e.genero,
    CASE WHEN e.edad < 25 THEN '16-24'
         WHEN e.edad < 35 THEN '25-34'
         WHEN e.edad < 45 THEN '35-44'
         ELSE '45+' END AS rango_edad,
    CASE WHEN e.anios_experiencia <= 2  THEN '0-2'
         WHEN e.anios_experiencia <= 5  THEN '3-5'
         WHEN e.anios_experiencia <= 10 THEN '6-10'
         WHEN e.anios_experiencia <= 15 THEN '11-15'
         ELSE '16+' END AS rango_experiencia,
    e.lugar_trabajo,
    e.tipo_contrato, e.dedicacion, e.modalidad_trabajo, e.tamanio_organizacion, e.pluriempleo,
    e.modalidad_pago, e.salario_dolarizado, e.recibe_bono,
    e.nivel_academico_alcanzado, e.estado_academico,
    c.nombre AS carrera,
    u.nombre AS universidad,
    e.salario_bruto_ars, e.salario_neto_ars,
    e.edad, e.anios_experiencia, e.anios_en_empresa,
    e.conformidad_salario, e.nivel_uso_ia
FROM oltp_normalizado.encuestados e
LEFT JOIN oltp_normalizado.carreras c ON c.id = e.carrera_id
LEFT JOIN oltp_normalizado.universidades u ON u.id = e.universidad_id;


-- dim_periodo
CREATE TABLE olap_encuesta.dim_periodo AS
SELECT
    id AS periodo_key,
    anio::text || '.0' || cuatrimestre::text AS edicion,
    anio,
    cuatrimestre,
    indice_ipc,
    valor_dolar_mep
FROM oltp_normalizado.periodos_encuesta;

-- dim_perfil
CREATE TABLE olap_encuesta.dim_perfil AS
SELECT ROW_NUMBER() OVER (ORDER BY puesto, seniority, genero, rango_edad, rango_experiencia) AS perfil_key, t.*
FROM (
    SELECT DISTINCT puesto, seniority, genero, rango_edad, rango_experiencia
    FROM olap_encuesta.v_encuestado_base
) t;

-- dim_ubicacion
CREATE TABLE olap_encuesta.dim_ubicacion AS
SELECT ROW_NUMBER() OVER (ORDER BY lugar_trabajo) AS ubicacion_key, t.*
FROM (SELECT DISTINCT lugar_trabajo FROM olap_encuesta.v_encuestado_base) t;


-- dim_empleo
CREATE TABLE olap_encuesta.dim_empleo AS
SELECT ROW_NUMBER() OVER (ORDER BY tipo_contrato, dedicacion, modalidad_trabajo, tamanio_organizacion, pluriempleo) AS empleo_key, t.*
FROM (
    SELECT DISTINCT tipo_contrato, dedicacion, modalidad_trabajo, tamanio_organizacion, pluriempleo
    FROM olap_encuesta.v_encuestado_base
) t;

-- dim_pago
CREATE TABLE olap_encuesta.dim_pago AS
SELECT ROW_NUMBER() OVER (ORDER BY modalidad_pago, salario_dolarizado, recibe_bono) AS pago_key, t.*
FROM (
    SELECT DISTINCT modalidad_pago, salario_dolarizado, recibe_bono
    FROM olap_encuesta.v_encuestado_base
) t;

-- dim_educacion
CREATE TABLE olap_encuesta.dim_educacion AS
SELECT ROW_NUMBER() OVER (ORDER BY nivel_academico_alcanzado, estado_academico, carrera, universidad) AS educacion_key, t.*
FROM (
    SELECT DISTINCT nivel_academico_alcanzado, estado_academico, carrera, universidad
    FROM olap_encuesta.v_encuestado_base
) t;

-- dim_tecnologia
CREATE TABLE olap_encuesta.dim_tecnologia AS
SELECT ROW_NUMBER() OVER (ORDER BY tipo, nombre) AS tecnologia_key, t.*
FROM (
    SELECT 'lenguaje'  AS tipo, nombre FROM oltp_normalizado.lenguajes
    UNION ALL SELECT 'framework', nombre FROM oltp_normalizado.frameworks_librerias
    UNION ALL SELECT 'base_datos', nombre FROM oltp_normalizado.bases_datos
    UNION ALL SELECT 'qa',         nombre FROM oltp_normalizado.qa_testing
) t;


-- dim_beneficio
CREATE TABLE olap_encuesta.dim_beneficio AS
SELECT id AS beneficio_key, descripcion
FROM oltp_normalizado.beneficios;


-- tablas puente
CREATE TABLE olap_encuesta.bridge_respuesta_tecnologia AS
SELECT x.id_encuestado, d.tecnologia_key
FROM (
    SELECT el.id_encuestado, 'lenguaje' AS tipo, l.nombre
      FROM oltp_normalizado.encuestado_lenguajes el
      JOIN oltp_normalizado.lenguajes l ON l.id = el.id_lenguajes
    UNION ALL
    SELECT ef.id_encuestado, 'framework', f.nombre
      FROM oltp_normalizado.encuestado_frameworks_librerias ef
      JOIN oltp_normalizado.frameworks_librerias f ON f.id = ef.id_frameworks_librerias
    UNION ALL
    SELECT eb.id_encuestado, 'base_datos', b.nombre
      FROM oltp_normalizado.encuestado_bases_datos eb
      JOIN oltp_normalizado.bases_datos b ON b.id = eb.id_bases_datos
    UNION ALL
    SELECT eq.id_encuestado, 'qa', q.nombre
      FROM oltp_normalizado.encuestado_qa_testing eq
      JOIN oltp_normalizado.qa_testing q ON q.id = eq.id_qa_testing
) x
JOIN olap_encuesta.dim_tecnologia d ON d.tipo = x.tipo AND d.nombre = x.nombre;

CREATE TABLE olap_encuesta.bridge_respuesta_beneficio AS
SELECT id_encuestado, id_beneficio AS beneficio_key
FROM oltp_normalizado.encuestado_beneficios;

-- fact_respuesta
CREATE TABLE olap_encuesta.fact_respuesta AS
SELECT
    b.id_encuestado,
    b.periodo_id AS periodo_key,
    dp.perfil_key,
    du.ubicacion_key,
    de.empleo_key,
    dg.pago_key,
    dd.educacion_key,
    b.salario_bruto_ars,
    b.salario_neto_ars,
    (b.salario_bruto_ars * ipc_base.indice_ipc / per.indice_ipc)::numeric(14,2) AS salario_bruto_real_ars,
    (b.salario_bruto_ars / per.valor_dolar_mep)::numeric(14,2)                  AS salario_bruto_usd_mep,
    b.edad, b.anios_experiencia, b.anios_en_empresa,
    b.conformidad_salario, b.nivel_uso_ia,
    (SELECT count(*) FROM olap_encuesta.bridge_respuesta_beneficio  x WHERE x.id_encuestado = b.id_encuestado) AS cant_beneficios,
    (SELECT count(*) FROM olap_encuesta.bridge_respuesta_tecnologia x WHERE x.id_encuestado = b.id_encuestado) AS cant_tecnologias
FROM olap_encuesta.v_encuestado_base b
JOIN oltp_normalizado.periodos_encuesta per ON per.id = b.periodo_id
CROSS JOIN (SELECT indice_ipc FROM oltp_normalizado.periodos_encuesta WHERE anio = 2026 AND cuatrimestre = 1) ipc_base
JOIN olap_encuesta.dim_perfil dp
  ON  dp.puesto IS NOT DISTINCT FROM b.puesto
  AND dp.seniority IS NOT DISTINCT FROM b.seniority
  AND dp.genero IS NOT DISTINCT FROM b.genero
  AND dp.rango_edad IS NOT DISTINCT FROM b.rango_edad
  AND dp.rango_experiencia IS NOT DISTINCT FROM b.rango_experiencia
JOIN olap_encuesta.dim_ubicacion du
  ON du.lugar_trabajo IS NOT DISTINCT FROM b.lugar_trabajo
JOIN olap_encuesta.dim_empleo de
  ON  de.tipo_contrato IS NOT DISTINCT FROM b.tipo_contrato
  AND de.dedicacion IS NOT DISTINCT FROM b.dedicacion
  AND de.modalidad_trabajo IS NOT DISTINCT FROM b.modalidad_trabajo
  AND de.tamanio_organizacion IS NOT DISTINCT FROM b.tamanio_organizacion
  AND de.pluriempleo IS NOT DISTINCT FROM b.pluriempleo
JOIN olap_encuesta.dim_pago dg
  ON  dg.modalidad_pago IS NOT DISTINCT FROM b.modalidad_pago
  AND dg.salario_dolarizado IS NOT DISTINCT FROM b.salario_dolarizado
  AND dg.recibe_bono IS NOT DISTINCT FROM b.recibe_bono
JOIN olap_encuesta.dim_educacion dd
  ON  dd.nivel_academico_alcanzado IS NOT DISTINCT FROM b.nivel_academico_alcanzado
  AND dd.estado_academico IS NOT DISTINCT FROM b.estado_academico
  AND dd.carrera IS NOT DISTINCT FROM b.carrera
  AND dd.universidad IS NOT DISTINCT FROM b.universidad;



