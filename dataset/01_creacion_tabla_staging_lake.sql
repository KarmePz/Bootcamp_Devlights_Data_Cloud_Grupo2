/*Tabla de STAGING
 Usarla para ingresar los nuevos datos que se van a ingresar (valga la redundancia) en las tablas de OLTP de a 1 periodo 
 a la vez.
*/
CREATE TABLE staging_lake.encuestados_staging (
	id int8 GENERATED ALWAYS AS IDENTITY( INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 START 1 CACHE 1 NO CYCLE) NOT NULL,
	donde_estas_trabajando varchar(100) NULL,
	dedicacion varchar(100) NULL,
	tipo_de_contrato varchar(100) NULL,
	ultimo_salario_mensual_o_retiro_bruto_en_pesos_argentinos float4 NULL,
	ultimo_salario_mensual_o_retiro_neto_en_pesos_argentinos float4 NULL,
	recibis_algun_tipo_de_bono varchar(100) NULL,
	contas_con_beneficios_adicionales text NULL,
	que_tan_conforme_estas_con_tus_ingresos_laborales int4 NULL,
	pluriempleo varchar(100) NULL,
	trabajo_de varchar(100) NULL,
	anos_de_experiencia int4 NULL,
	antiguedad_en_la_empresa_actual int4 NULL,
	plataformas_que_utilizas_en_tu_puesto_actual text NULL,
	lenguajes_de_programacion_o_tecnologias_que_utilices_en_tu_pues varchar(256) NULL,
	frameworksherramientas_y_librerias_que_utilices_en_tu_puesto_ac varchar(1024) NULL,
	bases_de_datos varchar(256) NULL,
	qa_testing varchar(256) NULL,
	que_tanto_estas_usando_copilotchatgpt_u_otras_herramientas_de_i int4 NULL,
	modalidad_de_trabajo varchar(100) NULL,
	maximo_nivel_de_estudios varchar(100) NULL,
	carrera varchar(128) NULL,
	institucion_educativa varchar(100) NULL,
	tengo_edad int4 NULL,
	genero varchar(100) NULL,
	sueldo_dolarizado bool NULL,
	seniority varchar(100) NULL,
	pagos_en_dolares varchar(100) NULL,
	cantidad_de_personas_en_tu_organizacion varchar(100) NULL,
	estado varchar(100) NULL,
	CONSTRAINT encuestados_staging_pk PRIMARY KEY (id)
);
