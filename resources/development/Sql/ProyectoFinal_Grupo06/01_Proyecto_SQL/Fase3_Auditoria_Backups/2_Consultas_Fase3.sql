/* =========================================================
   FASE 3 - CONSULTAS PARA LA EXPOSICIÓN
   Ejecutar por partes (cada bloque termina en GO).
   ========================================================= */
USE AkilFlowOperaciones;
GO

/* ---------------------------------------------------------
   1. AUDITORÍA
   --------------------------------------------------------- */

-- 1.1 La auditoría está encendida
SELECT name AS auditoria, is_state_enabled AS encendida FROM sys.server_audits;
SELECT name AS especificacion, is_state_enabled AS encendida FROM sys.database_audit_specifications;

-- 1.2 Generamos actividad: el operador lee e intenta borrar (falla)
EXECUTE AS USER = 'usr_operador';
    SELECT TOP 2 codigo, peso_kg FROM encomiendas;
    BEGIN TRY
        DELETE FROM encomiendas WHERE encomienda_id = 1;
    END TRY
    BEGIN CATCH
        PRINT 'Error esperado: ' + ERROR_MESSAGE();
    END CATCH;
REVERT;
GO

WAITFOR DELAY '00:00:02';   -- la auditoría escribe en el archivo cada segundo

-- 1.3 Leemos la bitácora: quién, cuándo, qué hizo y si se le permitió
SELECT TOP 10
       event_time        AS fecha_hora,
       action_id         AS accion,          -- SL = SELECT, DL = DELETE
       succeeded         AS permitido,
       database_principal_name AS usuario,
       object_name       AS objeto,
       statement         AS sentencia
FROM sys.fn_get_audit_file('C:\AkilFlow\Auditoria\*.sqlaudit', DEFAULT, DEFAULT)
WHERE database_name = 'AkilFlowOperaciones'
ORDER BY event_time DESC;
GO

/* ---------------------------------------------------------
   2. EXTENDED EVENTS: consultas de más de 2 segundos
   --------------------------------------------------------- */

-- 2.1 Esta consulta tarda 3 segundos -> la sesión XE la debe capturar
WAITFOR DELAY '00:00:03';
SELECT COUNT(*) AS encomiendas FROM encomiendas;
GO

-- 2.2 Esta es rápida -> NO se captura
SELECT COUNT(*) AS viajes FROM viajes;
GO

WAITFOR DELAY '00:00:02';

-- 2.3 Leemos el archivo .xel
SELECT x.evento.value('(event/@timestamp)[1]', 'DATETIME2')                         AS fecha_hora,
       x.evento.value('(event/data[@name="duration"]/value)[1]', 'BIGINT') / 1000000.0 AS segundos,
       x.evento.value('(event/action[@name="username"]/value)[1]', 'VARCHAR(100)')  AS usuario,
       x.evento.value('(event/data[@name="batch_text"]/value)[1]', 'VARCHAR(300)')  AS consulta
FROM sys.fn_xe_file_target_read_file('C:\AkilFlow\XEvents\consultas_lentas*.xel', NULL, NULL, NULL) f
CROSS APPLY (SELECT CAST(f.event_data AS XML) AS evento) x
ORDER BY fecha_hora DESC;
GO

/* ---------------------------------------------------------
   3. PLAN DE RESPALDOS: FULL -> DIFF -> LOG (cifrados con AES_256)
   Entre cada backup agregamos un vehículo para ver que no se pierde nada.
   --------------------------------------------------------- */
USE master;
GO

SELECT name, recovery_model_desc AS modelo FROM sys.databases WHERE name = 'AkilFlowOperaciones';

-- 3.1 Backup COMPLETO (FULL)
BACKUP DATABASE AkilFlowOperaciones TO DISK = 'C:\AkilFlow\Backups\AkilFlow_FULL.bak'
WITH FORMAT, INIT, CHECKSUM,
     ENCRYPTION (ALGORITHM = AES_256, SERVER CERTIFICATE = cert_backup);

INSERT INTO AkilFlowOperaciones.dbo.vehiculos (placa, marca, tipo, capacidad_kg)
VALUES ('DRP-001', 'Volvo', 'camion', 9000);

-- 3.2 Backup DIFERENCIAL: solo lo que cambió desde el FULL
BACKUP DATABASE AkilFlowOperaciones TO DISK = 'C:\AkilFlow\Backups\AkilFlow_DIFF.bak'
WITH DIFFERENTIAL, FORMAT, INIT, CHECKSUM,
     ENCRYPTION (ALGORITHM = AES_256, SERVER CERTIFICATE = cert_backup);

INSERT INTO AkilFlowOperaciones.dbo.vehiculos (placa, marca, tipo, capacidad_kg)
VALUES ('DRP-002', 'Scania', 'camion', 9500);

-- 3.3 Backup del LOG de transacciones
BACKUP LOG AkilFlowOperaciones TO DISK = 'C:\AkilFlow\Backups\AkilFlow_LOG.trn'
WITH FORMAT, INIT, CHECKSUM,
     ENCRYPTION (ALGORITHM = AES_256, SERVER CERTIFICATE = cert_backup);
GO

-- 3.4 Historial de backups (msdb)
SELECT TOP 3 database_name AS base,
       CASE type WHEN 'D' THEN 'FULL' WHEN 'I' THEN 'DIFF' WHEN 'L' THEN 'LOG' END AS tipo,
       backup_finish_date AS fecha,
       key_algorithm AS cifrado
FROM msdb.dbo.backupset
WHERE database_name = 'AkilFlowOperaciones'
ORDER BY backup_finish_date DESC;
GO

/* ---------------------------------------------------------
   4. SIMULACRO DE DESASTRE: restauramos la cadena en otra base
   NORECOVERY = "espera, todavía faltan backups"
   RECOVERY   = "último backup, deja la base lista para usar"
   --------------------------------------------------------- */
DECLARE @datos NVARCHAR(300) = CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS NVARCHAR(300));
DECLARE @mdf   NVARCHAR(300) = @datos + 'AkilFlowOperaciones_DR.mdf';
DECLARE @ldf   NVARCHAR(300) = @datos + 'AkilFlowOperaciones_DR_log.ldf';

IF DB_ID('AkilFlowOperaciones_DR') IS NOT NULL
    DROP DATABASE AkilFlowOperaciones_DR;

RESTORE DATABASE AkilFlowOperaciones_DR FROM DISK = 'C:\AkilFlow\Backups\AkilFlow_FULL.bak'
WITH MOVE 'AkilFlowOperaciones' TO @mdf, MOVE 'AkilFlowOperaciones_log' TO @ldf, NORECOVERY;

RESTORE DATABASE AkilFlowOperaciones_DR FROM DISK = 'C:\AkilFlow\Backups\AkilFlow_DIFF.bak'
WITH NORECOVERY;

RESTORE LOG AkilFlowOperaciones_DR FROM DISK = 'C:\AkilFlow\Backups\AkilFlow_LOG.trn'
WITH RECOVERY;
GO

-- 4.1 Validación: deben aparecer DRP-001 (vino en el DIFF) y DRP-002 (vino en el LOG)
SELECT placa, marca FROM AkilFlowOperaciones_DR.dbo.vehiculos WHERE placa LIKE 'DRP%';

SELECT (SELECT COUNT(*) FROM AkilFlowOperaciones.dbo.encomiendas)        AS encomiendas_original,
       (SELECT COUNT(*) FROM AkilFlowOperaciones_DR.dbo.encomiendas) AS encomiendas_restaurada;

DBCC CHECKDB ('AkilFlowOperaciones_DR') WITH NO_INFOMSGS;
PRINT 'CHECKDB sin errores: la base restaurada está íntegra.';
GO

/* Regla 3-2-1: 3 copias, en 2 medios distintos, 1 fuera de la empresa
   (ej. disco local + NAS + nube). RPO = 15 min (LOG), RTO = 1 hora. */

-- 4.2 Limpieza: borramos los vehículos de prueba y la base del simulacro
DELETE FROM AkilFlowOperaciones.dbo.vehiculos WHERE placa LIKE 'DRP%';
DROP DATABASE AkilFlowOperaciones_DR;
GO
