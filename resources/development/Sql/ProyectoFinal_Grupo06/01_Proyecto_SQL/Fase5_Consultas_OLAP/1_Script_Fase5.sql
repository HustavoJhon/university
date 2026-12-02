/* =========================================================
   PROYECTO FINAL BD2 - GRUPO 6 - Transportes Akil S.A.C.
   FASE 5: Vista para reportes (BI) y rol del analista
   ---------------------------------------------------------
   Requisito: Fase 4 terminada (o restaurar los .bak de la Fase 4).
   Ejecutar completo con F5. Al final crea C:\AkilFlow\AkilFlow_Fase5.bak
   Las consultas OLAP (ROLLUP, CUBE, funciones de ventana)
   están en 2_Consultas_Fase5.sql.
   ========================================================= */
USE AkilFlow_DW;
GO

/* ---------------------------------------------------------
   1. VISTA PARA REPORTES: junta la tabla de hechos con sus dimensiones
   (es la que se conectaría a Power BI o Excel)
   --------------------------------------------------------- */
CREATE OR ALTER VIEW vw_reporte_encomiendas
AS
SELECT t.fecha, t.anio, t.trimestre, t.mes, t.nombre_mes, t.temporada,
       s.ciudad AS sucursal, s.departamento,
       r.codigo AS ruta, r.origen, r.destino,
       v.placa, v.tipo AS tipo_vehiculo,
       f.estado, f.peso_kg, f.precio
FROM fact_encomiendas f
JOIN dim_tiempo   t ON t.sk_tiempo   = f.sk_tiempo
JOIN dim_sucursal s ON s.sk_sucursal = f.sk_sucursal
JOIN dim_ruta     r ON r.sk_ruta     = f.sk_ruta
JOIN dim_vehiculo v ON v.sk_vehiculo = f.sk_vehiculo;
GO

/* ---------------------------------------------------------
   2. SEGURIDAD DEL ANALISTA BI
   Solo puede leer la vista y las dimensiones, nunca el staging.
   --------------------------------------------------------- */
USE master;
GO
IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'login_analista')
    CREATE LOGIN login_analista WITH PASSWORD = 'Akil#Analista2026', CHECK_EXPIRATION = OFF;
GO

USE AkilFlow_DW;
GO
CREATE USER usr_analista FOR LOGIN login_analista;
CREATE ROLE rol_analista;

GRANT SELECT ON vw_reporte_encomiendas TO rol_analista;
GRANT SELECT ON dim_tiempo   TO rol_analista;
GRANT SELECT ON dim_sucursal TO rol_analista;
GRANT SELECT ON dim_ruta     TO rol_analista;
GRANT SELECT ON dim_vehiculo TO rol_analista;
DENY  SELECT ON stg_encomiendas TO rol_analista;
DENY  EXECUTE ON sp_etl_encomiendas TO rol_analista;

ALTER ROLE rol_analista ADD MEMBER usr_analista;
GO

PRINT 'FASE 5 TERMINADA: vista de reportes y rol_analista creados.';
GO

/* ---------------------------------------------------------
   BACKUP DE LA FASE 5: guarda la base tal como quedó en esta fase.
   Se restaura con 3_Restaurar_Fase5.sql
   --------------------------------------------------------- */
USE master;
GO
EXEC xp_create_subdir 'C:\AkilFlow';
BACKUP DATABASE AkilFlow TO DISK = 'C:\AkilFlow\AkilFlow_Fase5.bak'
WITH FORMAT, INIT, CHECKSUM;
BACKUP DATABASE AkilFlow_DW TO DISK = 'C:\AkilFlow\AkilFlow_DW_Fase5.bak'
WITH FORMAT, INIT, CHECKSUM;
GO
