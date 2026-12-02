/* =========================================================
   FASE 5 - CONSULTAS OLAP PARA LA EXPOSICIÓN
   Ejecutar por partes.
   ========================================================= */
USE dwh_AkilFlow;
GO

-- 1. ROLLUP: ingresos por año y trimestre, con subtotales y total general
--    (las filas con NULL son los subtotales)
SELECT anio, trimestre,
       COUNT(*)    AS encomiendas,
       SUM(precio) AS ingresos
FROM vw_reporte_encomiendas
GROUP BY ROLLUP (anio, trimestre)
ORDER BY anio, trimestre;

-- 2. ROLLUP: departamento > sucursal (drill-down geográfico)
SELECT ISNULL(departamento, 'TOTAL GENERAL') AS departamento,
       ISNULL(sucursal, 'Subtotal')          AS sucursal,
       SUM(precio) AS ingresos
FROM vw_reporte_encomiendas
GROUP BY ROLLUP (departamento, sucursal);

-- 3. CUBE: todas las combinaciones de tipo de vehículo x temporada
SELECT ISNULL(tipo_vehiculo, '(todos)') AS tipo_vehiculo,
       ISNULL(temporada, '(todas)')     AS temporada,
       SUM(peso_kg) AS kilos,
       SUM(precio)  AS ingresos
FROM vw_reporte_encomiendas
GROUP BY CUBE (tipo_vehiculo, temporada)
ORDER BY tipo_vehiculo, temporada;

-- 4. RANK: ranking de rutas por ingresos
SELECT ruta, origen, destino,
       SUM(precio) AS ingresos,
       RANK() OVER (ORDER BY SUM(precio) DESC) AS puesto
FROM vw_reporte_encomiendas
GROUP BY ruta, origen, destino;

-- 5. LAG y SUM OVER: ingreso de cada mes, el del mes anterior,
--    la diferencia y el acumulado del año
SELECT anio, mes, nombre_mes,
       SUM(precio) AS ingresos,
       LAG(SUM(precio)) OVER (ORDER BY anio, mes) AS mes_anterior,
       SUM(precio) - LAG(SUM(precio)) OVER (ORDER BY anio, mes) AS diferencia,
       SUM(SUM(precio)) OVER (PARTITION BY anio ORDER BY mes) AS acumulado_anio
FROM vw_reporte_encomiendas
GROUP BY anio, mes, nombre_mes
ORDER BY anio, mes;

-- 6. ROW_NUMBER: la mejor ruta de cada sucursal
SELECT sucursal, ruta, ingresos
FROM (
    SELECT sucursal, ruta, SUM(precio) AS ingresos,
           ROW_NUMBER() OVER (PARTITION BY sucursal ORDER BY SUM(precio) DESC) AS fila
    FROM vw_reporte_encomiendas
    GROUP BY sucursal, ruta
) x
WHERE fila = 1;

-- 7. SLICE: solo la sucursal de Jaén, por año
SELECT anio, COUNT(*) AS encomiendas, SUM(precio) AS ingresos
FROM vw_reporte_encomiendas
WHERE sucursal = 'JAÉN'
GROUP BY anio;

-- 8. DICE: Jaén y Bagua Grande, solo en campaña del café, solo camiones
SELECT sucursal, anio, SUM(peso_kg) AS kilos, SUM(precio) AS ingresos
FROM vw_reporte_encomiendas
WHERE sucursal IN ('JAÉN', 'BAGUA GRANDE')
  AND temporada = 'Campaña café'
  AND tipo_vehiculo = 'camion'
GROUP BY sucursal, anio
ORDER BY sucursal, anio;
GO

/* ---------------------------------------------------------
   9. PRUEBA DEL ROL ANALISTA
   (o entrar en SSMS con login_analista / Akil#Analista2026)
   --------------------------------------------------------- */
EXECUTE AS USER = 'usr_analista';
    SELECT USER_NAME() AS soy;

    -- Puede usar la vista
    SELECT TOP 5 * FROM vw_reporte_encomiendas;

    -- NO puede ver el staging -> error 229
    BEGIN TRY
        SELECT TOP 1 * FROM stg_encomiendas;
    END TRY
    BEGIN CATCH
        PRINT 'Analista: ' + ERROR_MESSAGE();
    END CATCH;

    -- NO puede ejecutar el ETL -> error 229
    BEGIN TRY
        EXEC sp_etl_encomiendas;
    END TRY
    BEGIN CATCH
        PRINT 'Analista: ' + ERROR_MESSAGE();
    END CATCH;
REVERT;
GO
