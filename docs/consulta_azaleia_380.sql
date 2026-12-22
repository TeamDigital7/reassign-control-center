-- Diagnostico: Azaleia / Olympikus y bodega 380 en la tabla de stock.
-- Pegar tal cual en la consola de BigQuery. Es SOLO LECTURA.
--
-- Devuelve una fila por tienda de la lista de Azaleia + 320/380/400 con lo
-- que la app veria en el ultimo dia de corte. Si una tienda sale con
-- filas_ultimo_dia = 0, la tabla no trae su stock y la app no puede
-- reasignarle nada, aunque este en la prioridad.

DECLARE tiendas ARRAY<STRING> DEFAULT [
  '320', '380', '400',
  '161', '162', '163', '164', '165', '166', '167', '168', '169',
  '170', '171', '172', '174', '175'
];

WITH base AS (
  SELECT
    CAST(s.codigo_tienda AS STRING) AS cod_crudo,
    REGEXP_REPLACE(TRIM(CAST(s.codigo_tienda AS STRING)), r'^0+|[.]0+$', '') AS cod_tienda,
    COALESCE(SAFE_CAST(CAST(s.fecha_corte AS STRING) AS DATE),
             SAFE_CAST(LEFT(CAST(s.fecha_corte AS STRING), 10) AS DATE)) AS dia_corte,
    COALESCE(SAFE_CAST(CAST(s.stock_tiendas AS STRING) AS FLOAT64), 0) AS stock_tiendas,
    COALESCE(SAFE_CAST(CAST(s.stock_bodega  AS STRING) AS FLOAT64), 0) AS stock_bodega
  FROM `forus-analitica-prod-datalake.bronze.stg_pe_central_stock_bi` AS s
),
ultimo AS (SELECT MAX(dia_corte) AS dia FROM base)
SELECT
  t AS cod_tienda,
  (SELECT CAST(dia AS STRING) FROM ultimo)                                   AS ultimo_dia_tabla,
  COUNTIF(b.cod_tienda IS NOT NULL)                                          AS filas_toda_la_tabla,
  MAX(b.dia_corte)                                                           AS ultimo_dia_de_la_tienda,
  COUNTIF(b.dia_corte = (SELECT dia FROM ultimo))                            AS filas_ultimo_dia,
  SUM(IF(b.dia_corte = (SELECT dia FROM ultimo), b.stock_tiendas, 0))        AS stock_tiendas_ultimo_dia,
  SUM(IF(b.dia_corte = (SELECT dia FROM ultimo), b.stock_bodega,  0))        AS stock_bodega_ultimo_dia,
  STRING_AGG(DISTINCT b.cod_crudo LIMIT 3)                                   AS como_viene_el_codigo
FROM UNNEST(tiendas) AS t
LEFT JOIN base AS b ON b.cod_tienda = t
GROUP BY t
ORDER BY SAFE_CAST(t AS INT64);
