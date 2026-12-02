/* =========================================================
   RESTAURAR LA BASE TAL COMO QUEDA AL TERMINAR LA FASE 5
   1. Copiar AkilFlow_Fase5.bak y AkilFlow_DW_Fase5.bak en C:\AkilFlow\
   2. Ejecutar con F5.
   ========================================================= */
USE master;
GO

DECLARE @carpeta NVARCHAR(200) = 'C:\AkilFlow\';   -- <<< carpeta donde está el .bak
DECLARE @datos   NVARCHAR(300) = CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS NVARCHAR(300));
DECLARE @bak     NVARCHAR(300) = @carpeta + 'AkilFlow_Fase5.bak';
DECLARE @mdf     NVARCHAR(300) = @datos + 'AkilFlow.mdf';
DECLARE @ldf     NVARCHAR(300) = @datos + 'AkilFlow_log.ldf';

IF DB_ID('AkilFlow') IS NOT NULL
    ALTER DATABASE AkilFlow SET SINGLE_USER WITH ROLLBACK IMMEDIATE;

RESTORE DATABASE AkilFlow FROM DISK = @bak
WITH MOVE 'AkilFlow'     TO @mdf,
     MOVE 'AkilFlow_log' TO @ldf,
     REPLACE, RECOVERY;

-- Data Warehouse
SET @bak = @carpeta + 'AkilFlow_DW_Fase5.bak';
SET @mdf = @datos + 'AkilFlow_DW.mdf';
SET @ldf = @datos + 'AkilFlow_DW_log.ldf';

IF DB_ID('AkilFlow_DW') IS NOT NULL
    ALTER DATABASE AkilFlow_DW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;

RESTORE DATABASE AkilFlow_DW FROM DISK = @bak
WITH MOVE 'AkilFlow_DW'     TO @mdf,
     MOVE 'AkilFlow_DW_log' TO @ldf,
     REPLACE, RECOVERY;
GO

/* ---------------------------------------------------------
   Lo que vive en master NO viene en el .bak: lo volvemos a crear
   --------------------------------------------------------- */

-- 1. Logins + unir los usuarios huérfanos
IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'login_operador')
    CREATE LOGIN login_operador   WITH PASSWORD = 'Akil#Operador2026',   CHECK_EXPIRATION = OFF;
IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'login_supervisor')
    CREATE LOGIN login_supervisor WITH PASSWORD = 'Akil#Supervisor2026', CHECK_EXPIRATION = OFF;
IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'login_auditor')
    CREATE LOGIN login_auditor    WITH PASSWORD = 'Akil#Auditor2026',    CHECK_EXPIRATION = OFF;
IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'login_analista')
    CREATE LOGIN login_analista   WITH PASSWORD = 'Akil#Analista2026',   CHECK_EXPIRATION = OFF;
GO

USE AkilFlow_DW;
GO
ALTER USER usr_analista WITH LOGIN = login_analista;
GO

USE AkilFlow;
GO
ALTER USER usr_operador   WITH LOGIN = login_operador;
ALTER USER usr_supervisor WITH LOGIN = login_supervisor;
ALTER USER usr_auditor    WITH LOGIN = login_auditor;
GO

-- 2. Clave maestra protegida con la clave de ESTE servidor
OPEN MASTER KEY DECRYPTION BY PASSWORD = 'Akil#ClaveMaestra2026';
BEGIN TRY
    ALTER MASTER KEY ADD ENCRYPTION BY SERVICE MASTER KEY;
END TRY
BEGIN CATCH
    PRINT 'La clave maestra ya estaba protegida por este servidor.';
END CATCH;
CLOSE MASTER KEY;
GO

-- 3. Auditoría (la especificación de la base vino en el .bak pero
--    apunta a la auditoría del otro servidor: la borramos y la creamos de nuevo)
IF EXISTS (SELECT * FROM sys.database_audit_specifications WHERE name = 'Audit_Base_AkilFlow')
BEGIN
    ALTER DATABASE AUDIT SPECIFICATION Audit_Base_AkilFlow WITH (STATE = OFF);
    DROP DATABASE AUDIT SPECIFICATION Audit_Base_AkilFlow;
END
GO

USE master;
GO
EXEC xp_create_subdir 'C:\AkilFlow\Auditoria';
EXEC xp_create_subdir 'C:\AkilFlow\XEvents';
EXEC xp_create_subdir 'C:\AkilFlow\Backups';

IF EXISTS (SELECT * FROM sys.server_audit_specifications WHERE name = 'Audit_Servidor_AkilFlow')
BEGIN
    ALTER SERVER AUDIT SPECIFICATION Audit_Servidor_AkilFlow WITH (STATE = OFF);
    DROP SERVER AUDIT SPECIFICATION Audit_Servidor_AkilFlow;
END
IF EXISTS (SELECT * FROM sys.server_audits WHERE name = 'Audit_AkilFlow')
BEGIN
    ALTER SERVER AUDIT Audit_AkilFlow WITH (STATE = OFF);
    DROP SERVER AUDIT Audit_AkilFlow;
END
GO

CREATE SERVER AUDIT Audit_AkilFlow TO FILE (FILEPATH = 'C:\AkilFlow\Auditoria\');
ALTER SERVER AUDIT Audit_AkilFlow WITH (STATE = ON);

CREATE SERVER AUDIT SPECIFICATION Audit_Servidor_AkilFlow
FOR SERVER AUDIT Audit_AkilFlow
    ADD (FAILED_LOGIN_GROUP),
    ADD (SERVER_PERMISSION_CHANGE_GROUP)
WITH (STATE = ON);
GO

USE AkilFlow;
GO
CREATE DATABASE AUDIT SPECIFICATION Audit_Base_AkilFlow
FOR SERVER AUDIT Audit_AkilFlow
    ADD (SELECT, INSERT, UPDATE, DELETE ON dbo.encomiendas BY public),
    ADD (INSERT, UPDATE, DELETE ON dbo.viajes BY public),
    ADD (DATABASE_PERMISSION_CHANGE_GROUP)
WITH (STATE = ON);
GO

-- 4. Extended Events
USE master;
GO
IF EXISTS (SELECT * FROM sys.server_event_sessions WHERE name = 'XE_Consultas_Lentas')
    DROP EVENT SESSION XE_Consultas_Lentas ON SERVER;
GO
CREATE EVENT SESSION XE_Consultas_Lentas ON SERVER
ADD EVENT sqlserver.sql_batch_completed (
    ACTION (sqlserver.username, sqlserver.database_name)
    WHERE duration > 2000000
)
ADD TARGET package0.event_file (SET filename = 'C:\AkilFlow\XEvents\consultas_lentas.xel')
WITH (STARTUP_STATE = ON, MAX_DISPATCH_LATENCY = 1 SECONDS);
GO
ALTER EVENT SESSION XE_Consultas_Lentas ON SERVER STATE = START;
GO

-- 5. Certificado para cifrar los backups
IF NOT EXISTS (SELECT * FROM sys.symmetric_keys WHERE name = '##MS_DatabaseMasterKey##')
    CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'Akil#MasterServidor2026';
GO
IF NOT EXISTS (SELECT * FROM sys.certificates WHERE name = 'cert_backup')
    CREATE CERTIFICATE cert_backup WITH SUBJECT = 'Certificado para cifrar los backups';
GO

USE AkilFlow;
SELECT 'Fase 5 restaurada' AS estado,
       (SELECT recovery_model_desc FROM sys.databases WHERE name = 'AkilFlow') AS modelo,
       (SELECT is_state_enabled FROM sys.server_audits WHERE name = 'Audit_AkilFlow') AS auditoria_on,
       (SELECT COUNT(*) FROM sys.dm_xe_sessions WHERE name = 'XE_Consultas_Lentas') AS xe_activa;
GO
