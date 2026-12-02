/* =========================================================
   FASE 1 - CONSULTAS PARA LA EXPOSICIÓN
   Ejecutar por partes (seleccionar el bloque y F5).
   ========================================================= */
USE AkilFlow;
GO

-- 1. Tablas y cantidad de filas
SELECT t.name AS tabla, SUM(p.rows) AS filas
FROM sys.tables t
JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
GROUP BY t.name
ORDER BY t.name;

-- 2. Restricciones del modelo (PK, FK, UNIQUE, CHECK, DEFAULT)
SELECT OBJECT_NAME(parent_object_id) AS tabla, type_desc AS tipo, name AS restriccion
FROM sys.objects
WHERE type IN ('PK', 'F', 'UQ', 'C', 'D')
ORDER BY tabla, tipo;

-- 3. Probar un CHECK: esto debe FALLAR (peso negativo)
BEGIN TRY
    INSERT INTO encomiendas (codigo, viaje_id, remitente, dni_remitente, destinatario,
                             telefono_destinatario, peso_kg, precio)
    VALUES ('ENCERROR', 1, 'Prueba', '12345678', 'Prueba', '999999999', -5, 10);
END TRY
BEGIN CATCH
    PRINT 'Error esperado: ' + ERROR_MESSAGE();
END CATCH;

-- 4. Consulta con JOIN: encomiendas e ingresos por ruta
SELECT r.codigo AS ruta, so.ciudad AS origen, sd.ciudad AS destino,
       COUNT(*) AS encomiendas, SUM(e.precio) AS ingresos
FROM encomiendas e
JOIN viajes v      ON v.viaje_id = e.viaje_id
JOIN rutas r       ON r.ruta_id = v.ruta_id
JOIN sucursales so ON so.sucursal_id = r.origen_id
JOIN sucursales sd ON sd.sucursal_id = r.destino_id
GROUP BY r.codigo, so.ciudad, sd.ciudad
ORDER BY ingresos DESC;

-- 5. Índices de la base (CLUSTERED = PK, NONCLUSTERED = los nuestros)
SELECT OBJECT_NAME(i.object_id) AS tabla, i.name AS indice, i.type_desc AS tipo
FROM sys.indexes i
JOIN sys.tables t ON t.object_id = i.object_id
WHERE i.name IS NOT NULL
ORDER BY tabla, tipo;
GO

/* ---------------------------------------------------------
   6. DEMO DEL ÍNDICE (activar "Incluir plan de ejecución real" con Ctrl+M)
   Mirar la pestaña "Mensajes": lecturas lógicas.
   --------------------------------------------------------- */
SET STATISTICS IO ON;

-- 6.1 SIN el índice: SQL Server recorre toda la tabla (Clustered Index Scan)
DROP INDEX IX_encomiendas_fecha ON encomiendas;

SELECT fecha_registro, peso_kg, precio
FROM encomiendas
WHERE fecha_registro BETWEEN '2026-11-01' AND '2026-11-07';

-- 6.2 CON el índice: va directo a las filas (Index Seek), muchas menos lecturas
CREATE NONCLUSTERED INDEX IX_encomiendas_fecha
    ON encomiendas (fecha_registro)
    INCLUDE (peso_kg, precio);

SELECT fecha_registro, peso_kg, precio
FROM encomiendas
WHERE fecha_registro BETWEEN '2026-11-01' AND '2026-11-07';

SET STATISTICS IO OFF;
GO
