-- Procedimiento de Insercion a la tabla normalizada de ENCUESTADOS
-- Correr esto antes que el archivo 04 para evitar errores de que no se encuentra ningún procedimiento. 
CREATE OR REPLACE PROCEDURE oltp_normalizado.cargar_encuestados(IN per_anio SMALLINT, IN per_cuatrimestre SMALLINT)
LANGUAGE plpgsql
AS $$
DECLARE
    v_periodo_id INT;
    v_filas_insertadas BIGINT;
BEGIN
    --Primero se busca el ID del periodo correspondiente:
    SELECT pe.id
    INTO v_periodo_id
    FROM oltp_normalizado.periodos_encuesta AS pe
    WHERE pe.anio = per_anio AND pe.cuatrimestre = per_cuatrimestre;
    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No existe un período para el año % y cuatrimestre %.',
            per_anio, per_cuatrimestre;
    END IF;

	--Despues se insertan los encuestados:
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
        (LOWER(es.recibis_algun_tipo_de_bono) NOT LIKE 'no'),
        es.trabajo_de,
        es.pluriempleo,
        es.anos_de_experiencia,
        es.antiguedad_en_la_empresa_actual,
        es.maximo_nivel_de_estudios,
        es.dedicacion,
        v_periodo_id,
        COALESCE(es.sueldo_dolarizado, FALSE),
        es.estado,
        es.pagos_en_dolares,
        es.modalidad_de_trabajo,
        es.cantidad_de_personas_en_tu_organizacion,
        es.que_tanto_estas_usando_copilotchatgpt_u_otras_herramientas_de_i
    FROM staging_lake.encuestados_staging AS es
    WHERE es.tengo_edad > 16
      AND es.ultimo_salario_mensual_o_retiro_bruto_en_pesos_argentinos > 0
    ON CONFLICT (id) DO NOTHING;

	--Raise como diagnostics nomas...
    GET DIAGNOSTICS v_filas_insertadas = ROW_COUNT;
    RAISE NOTICE 'Se insertaron % encuestados para el período %/%', v_filas_insertadas, per_anio, per_cuatrimestre;
END;
$$;