--Insercion de valores posibles a LENGUAJES =============================================================:
INSERT INTO oltp_normalizado.lenguajes (nombre)
SELECT DISTINCT btrim(valores) AS nombre
FROM staging_lake.encuestados_staging AS es
CROSS JOIN LATERAL UNNEST(string_to_array(lower(regexp_replace(es.lenguajes_de_programacion_o_tecnologias_que_utilices_en_tu_pues, '\s', '', 'g')), ',')) AS valores
WHERE nullif(BTRIM(valores), '') IS NOT NULL
	AND BTRIM(valores) <> '-'
	AND BTRIM(valores) <> '.'
ON CONFLICT (nombre) DO NOTHING;

--Insercion de valores posibles a FRAMEWORKS_LIBRERIAS =============================================================:
INSERT INTO oltp_normalizado.frameworks_librerias (nombre)
SELECT DISTINCT btrim(valores) AS nombre
FROM staging_lake.encuestados_staging AS es
CROSS JOIN LATERAL UNNEST(string_to_array(lower(regexp_replace(es.frameworksherramientas_y_librerias_que_utilices_en_tu_puesto_ac, '\s', '', 'g')), ',')) AS valores
WHERE nullif(BTRIM(valores), '') IS NOT NULL
	AND BTRIM(valores) <> '-'
	AND BTRIM(valores) <> '.'
ON CONFLICT (nombre) DO NOTHING;

--Insercion de valores posibles a QA_TESTING =============================================================:
INSERT INTO oltp_normalizado.qa_testing (nombre)
SELECT DISTINCT btrim(valores) AS nombre
FROM staging_lake.encuestados_staging AS es
CROSS JOIN LATERAL UNNEST(string_to_array(lower(regexp_replace(es.qa_testing, '\s', '', 'g')), ',')) AS valores
WHERE nullif(BTRIM(valores), '') IS NOT NULL
	AND BTRIM(valores) <> '-'
	AND BTRIM(valores) <> '.'
ON CONFLICT (nombre) DO NOTHING;

--Insercion de valores posibles a BASES_DATOS =============================================================:
INSERT INTO oltp_normalizado.bases_datos (nombre)
SELECT DISTINCT btrim(valores) AS nombre
FROM staging_lake.encuestados_staging AS es
CROSS JOIN LATERAL UNNEST(string_to_array(lower(regexp_replace(es.bases_de_datos, '\s', '', 'g')), ',')) AS valores
WHERE nullif(BTRIM(valores), '') IS NOT NULL
	AND BTRIM(valores) <> '-'
	AND BTRIM(valores) <> '.'
ON CONFLICT (nombre) DO NOTHING;

--Insercion de valores posibles a BENEFICIOS =============================================================:
INSERT INTO oltp_normalizado.beneficios (descripcion)
SELECT DISTINCT btrim(valores) AS descripcion
FROM staging_lake.encuestados_staging AS es
CROSS JOIN LATERAL UNNEST(string_to_array(lower(es.contas_con_beneficios_adicionales), ',')) AS valores
WHERE nullif(BTRIM(valores), '') IS NOT NULL
	AND BTRIM(valores) <> '-'
	AND BTRIM(valores) <> '.'
	AND char_length(BTRIM(valores)) <= 200
ON CONFLICT (descripcion) DO NOTHING;


--Insercion de periodos a periodos_encuesta =============================================================:
INSERT INTO oltp_normalizado.periodos_encuesta (anio, cuatrimestre, indice_ipc, valor_dolar_oficial) VALUES
(2024, 1, 4261.5324, 890.5),
(2024, 2, 7313.954, 969.5),
(2025, 1, 7864.1257, 1165),
(2025, 2, 9603.8623, 1425),
(2026, 1, 12785.9321, 1450);


--Inserción de respuestas de STAGING_LAKE a la tabla de ENCUESTAS normalizada =============================================================:
/*Hay dos opciones, una es manualmente usando el INSERT con el valor del ID de periodos_encuesta hardcodeado,
 * O con la llamada al procedimiento debajo de este que hace lo mismo, pero en el que se debe ingresar el año y
 * numero de cuatrimestre. 
 */
/*
INSERT INTO oltp_normalizado.encuestados 
(
	id,
	edad,
	genero,
	lugar_trabajo,
	tipo_contrato,
	salario_bruto_ars,
	salario_neto_ars,
	conformidad_salario,
	recibe_bono,
	puesto,
	pluriempleo,
	anios_experiencia,
	anios_en_empresa,
	nivel_academico_alcanzado,
	dedicacion,
	periodo_id,
	salario_dolarizado,
	estado_academico,
	modalidad_pago,
	modalidad_trabajo,
	tamanio_organizacion, 
	nivel_uso_ia
) 
SELECT
	es.id,
	es.tengo_edad,
	es.genero,
	es.donde_estas_trabajando,
	es.tipo_de_contrato,
	es.ultimo_salario_mensual_o_retiro_bruto_en_pesos_argentinos,
	es.ultimo_salario_mensual_o_retiro_neto_en_pesos_argentinos,
	es.que_tan_conforme_estas_con_tus_ingresos_laborales,
	(lower(es.recibis_algun_tipo_de_bono) NOT LIKE 'no'),
	es.trabajo_de,
	es.pluriempleo,
	es.anos_de_experiencia,
	es.antiguedad_en_la_empresa_actual,
	es.maximo_nivel_de_estudios,
	es.dedicacion,
	1,
	es.sueldo_dolarizado,
	es.estado,
	es.pagos_en_dolares,
	es.modalidad_de_trabajo,
	es.cantidad_de_personas_en_tu_organizacion,
	es.que_tanto_estas_usando_copilotchatgpt_u_otras_herramientas_de_i
FROM staging_lake.encuestados_staging AS es
ON CONFLICT (id) DO NOTHING; 
*/


CALL oltp_normalizado.cargar_encuestados(2025::smallint, 1::smallint); --Insertará las respuestas con el ID del periodo del año 2025, primer cuatrimestre, en este caso 3.


--Insercion de las relaciones entre encuestados y LENGUAJES =============================================================:
INSERT INTO oltp_normalizado.encuestado_lenguajes (
    id_encuestado,
    id_lenguajes
)
SELECT DISTINCT es.id, l.id 
FROM staging_lake.encuestados_staging AS es
CROSS JOIN LATERAL UNNEST(string_to_array(lower(regexp_replace(es.lenguajes_de_programacion_o_tecnologias_que_utilices_en_tu_pues, '\s', '', 'g')), ',')) AS valores
JOIN oltp_normalizado.lenguajes AS l ON l.nombre = btrim(valores) 
WHERE nullif(BTRIM(valores), '') IS NOT NULL
	AND BTRIM(valores) <> '-'
	AND BTRIM(valores) <> '.'
ON CONFLICT DO NOTHING;

--Insercion de las relaciones entre encuestados y FRAMEWORKS_LIBRERIAS =============================================================:
INSERT INTO oltp_normalizado.encuestado_frameworks_librerias (
    id_encuestado,
    id_frameworks_librerias 
)
SELECT DISTINCT es.id, fl.id 
FROM staging_lake.encuestados_staging AS es
CROSS JOIN LATERAL UNNEST(string_to_array(lower(regexp_replace(es.frameworksherramientas_y_librerias_que_utilices_en_tu_puesto_ac, '\s', '', 'g')), ',')) AS valores
JOIN oltp_normalizado.frameworks_librerias AS fl ON fl.nombre = btrim(valores) 
WHERE nullif(BTRIM(valores), '') IS NOT NULL
	AND BTRIM(valores) <> '-'
	AND BTRIM(valores) <> '.'
ON CONFLICT DO NOTHING;

--Insercion de las relaciones entre encuestados y QA_TESTING =============================================================:
INSERT INTO oltp_normalizado.encuestado_qa_testing (
    id_encuestado,
    id_qa_testing 
)
SELECT DISTINCT es.id, qt.id 
FROM staging_lake.encuestados_staging AS es
CROSS JOIN LATERAL UNNEST(string_to_array(lower(regexp_replace(es.qa_testing, '\s', '', 'g')), ',')) AS valores
JOIN oltp_normalizado.qa_testing AS qt ON qt.nombre = btrim(valores) 
WHERE nullif(BTRIM(valores), '') IS NOT NULL
	AND BTRIM(valores) <> '-'
	AND BTRIM(valores) <> '.'
ON CONFLICT DO NOTHING;

--Insercion de las relaciones entre encuestados y BASES_DATOS =============================================================:
INSERT INTO oltp_normalizado.encuestado_bases_datos ( 
    id_encuestado,
    id_bases_datos
)
SELECT DISTINCT es.id, bd.id 
FROM staging_lake.encuestados_staging AS es
CROSS JOIN LATERAL UNNEST(string_to_array(lower(regexp_replace(es.bases_de_datos, '\s', '', 'g')), ',')) AS valores
JOIN oltp_normalizado.bases_datos AS bd ON bd.nombre = btrim(valores) 
WHERE nullif(BTRIM(valores), '') IS NOT NULL
	AND BTRIM(valores) <> '-'
	AND BTRIM(valores) <> '.'
ON CONFLICT DO NOTHING;

--Insercion de las relaciones entre encuestados y BENEFICIOS =============================================================:
INSERT INTO oltp_normalizado.encuestado_beneficios (
    id_encuestado,
    id_beneficio
)
SELECT DISTINCT es.id, b.id 
FROM staging_lake.encuestados_staging AS es
CROSS JOIN LATERAL UNNEST(string_to_array(lower(es.contas_con_beneficios_adicionales), ',')) AS valores
JOIN oltp_normalizado.beneficios AS b ON b.descripcion = btrim(valores) 
WHERE nullif(BTRIM(valores), '') IS NOT NULL
	AND BTRIM(valores) <> '-'
	AND BTRIM(valores) <> '.'
ON CONFLICT DO NOTHING;

--Insercion de carreras y universidades =============================================================:
INSERT INTO oltp_normalizado.carreras (nombre)
SELECT DISTINCT BTRIM(es.carrera)
FROM staging_lake.encuestados_staging AS es
WHERE NULLIF(BTRIM(es.carrera), '') IS NOT NULL
ON CONFLICT (nombre) DO NOTHING;


INSERT INTO oltp_normalizado.universidades (nombre)
SELECT DISTINCT BTRIM(es.institucion_educativa)
FROM staging_lake.encuestados_staging AS es
WHERE NULLIF(BTRIM(es.institucion_educativa), '') IS NOT NULL
ON CONFLICT (nombre) DO NOTHING;


INSERT INTO oltp_normalizado.universidad_carrera (
    id_carrera,
    id_universidad
) 
SELECT DISTINCT c.id, u.id
FROM staging_lake.encuestados_staging AS es
INNER JOIN oltp_normalizado.carreras AS c ON c.nombre = BTRIM(es.carrera)
INNER JOIN oltp_normalizado.universidades AS u ON u.nombre = BTRIM(es.institucion_educativa)
WHERE NULLIF(BTRIM(es.carrera), '') IS NOT NULL AND NULLIF(BTRIM(es.institucion_educativa), '') IS NOT NULL
ON CONFLICT DO NOTHING;


-- Se ejecuta una sola vez
ALTER TABLE oltp_normalizado.encuestados
    ADD COLUMN IF NOT EXISTS universidad_id INTEGER;

ALTER TABLE oltp_normalizado.encuestados
    ADD CONSTRAINT fk_encuestados_universidad
        FOREIGN KEY (universidad_id) REFERENCES oltp_normalizado.universidades (id)
        ON DELETE SET NULL ON UPDATE CASCADE;

--Enlazar cada encuestado con su carrera y universidad correspondiente =============================================================:
UPDATE oltp_normalizado.encuestados AS e
SET carrera_id = c.id, universidad_id = u.id
FROM staging_lake.encuestados_staging AS es
LEFT JOIN oltp_normalizado.carreras AS c ON c.nombre = BTRIM(es.carrera)
LEFT JOIN oltp_normalizado.universidades AS u ON u.nombre = BTRIM(es.institucion_educativa)
WHERE e.id = es.id;