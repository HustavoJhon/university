/* =========================================================
   FASE 4 - CONSULTAS PARA LA EXPOSICIÓN
   Ejecutar por partes.
   ========================================================= */
USE dwh_AkilFlow;
GO

-- 1. Tablas del Data Warehouse y sus filas
SELECT 'stg_encomiendas'  AS tabla, COUNT(*) AS filas FROM stg_encomiendas
UNION ALL SELECT 'dim_tiempo',       COUNT(*) FROM dim_tiempo
UNION ALL SELECT 'dim_sucursal',     COUNT(*) FROM dim_sucursal
UNION ALL SELECT 'dim_ruta',         COUNT(*) FROM dim_ruta
UNION ALL SELECT 'dim_vehiculo',     COUNT(*) FROM dim_vehiculo
UNION ALL SELECT 'fact_encomiendas', COUNT(*) FROM fact_encomiendas;

-- 2. Claves subrogadas: sk_ruta (DW) vs ruta_id (OLTP)
SELECT * FROM dim_ruta;

-- 3. Conciliación: el OLTP y el DW deben tener los mismos totales
SELECT 'OLTP' AS origen, COUNT(*) AS encomiendas, SUM(precio) AS ingresos FROM AkilFlowOperaciones.dbo.encomiendas
UNION ALL
SELECT 'DW',             COUNT(*),                SUM(precio)              FROM fact_encomiendas;

-- 4. Consulta en estrella: la tabla de hechos unida a sus dimensiones
SELECT TOP 10 t.fecha, s.ciudad AS sucursal, r.codigo AS ruta, v.placa, f.peso_kg, f.precio
FROM fact_encomiendas f
JOIN dim_tiempo   t ON t.sk_tiempo   = f.sk_tiempo
JOIN dim_sucursal s ON s.sk_sucursal = f.sk_sucursal
JOIN dim_ruta     r ON r.sk_ruta     = f.sk_ruta
JOIN dim_vehiculo v ON v.sk_vehiculo = f.sk_vehiculo
ORDER BY t.fecha DESC;
GO

/* ---------------------------------------------------------
   5. CARGA INCREMENTAL
   Simulamos un nuevo día: un viaje con 3 encomiendas nuevas y una
   encomienda que cambia de estado. Luego volvemos a ejecutar el ETL.
   --------------------------------------------------------- */
USE AkilFlowOperaciones;
GO

-- (si ya se ejecutó antes, no se vuelven a insertar)
IF NOT EXISTS (SELECT * FROM encomiendas WHERE codigo = 'NUEVA01')
BEGIN
    INSERT INTO viajes (ruta_id, vehiculo_id, conductor_id, fecha_salida, estado)
    VALUES (1, 1, 1, '2026-12-01', 'programado');

    DECLARE @viaje INT = SCOPE_IDENTITY();

    OPEN SYMMETRIC KEY llave_akilflow DECRYPTION BY CERTIFICATE cert_akilflow;

    INSERT INTO encomiendas (codigo, viaje_id, remitente, destinatario, peso_kg, precio,
                             fecha_registro, dni_cifrado, telefono_cifrado)
    VALUES
    ('NUEVA01', @viaje, 'Café Huabal',  'Exportadora CIX', 50, 27.50, '2026-12-01',
        ENCRYPTBYKEY(KEY_GUID('llave_akilflow'), '45612378'), ENCRYPTBYKEY(KEY_GUID('llave_akilflow'), '987654321')),
    ('NUEVA02', @viaje, 'Agro Jaén',    'Mercado Moshoqueque', 30, 16.50, '2026-12-01',
        ENCRYPTBYKEY(KEY_GUID('llave_akilflow'), '41239876'), ENCRYPTBYKEY(KEY_GUID('llave_akilflow'), '976543210')),
    ('NUEVA03', @viaje, 'Rosa Chávez',  'Pedro Ruiz', 5, 2.75, '2026-12-01',
        ENCRYPTBYKEY(KEY_GUID('llave_akilflow'), '47896541'), ENCRYPTBYKEY(KEY_GUID('llave_akilflow'), '965432109'));

    CLOSE SYMMETRIC KEY llave_akilflow;
END

-- Una encomienda antigua cambia de estado
UPDATE encomiendas SET estado = 'en_transito' WHERE codigo = 'ENC000001';
GO

-- Ejecutamos el ETL otra vez
USE dwh_AkilFlow;
EXEC sp_etl_encomiendas;

-- La bitácora muestra 3 filas más en la tabla de hechos
SELECT * FROM etl_log ORDER BY log_id;

-- Y el cambio de estado también llegó al DW (MERGE -> UPDATE)
SELECT encomienda_id, estado FROM fact_encomiendas WHERE encomienda_id = 1;

-- La conciliación sigue cuadrando
SELECT 'OLTP' AS origen, COUNT(*) AS encomiendas, SUM(precio) AS ingresos FROM AkilFlowOperaciones.dbo.encomiendas
UNION ALL
SELECT 'DW',             COUNT(*),                SUM(precio)              FROM fact_encomiendas;
GO
