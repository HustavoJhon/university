/* =========================================================
   PROYECTO FINAL BD2 - GRUPO 6 - Transportes Akil S.A.C.
   FASE 3: Auditoría, Extended Events y plan de respaldos (DRP)
   ---------------------------------------------------------
   Requisito: Fase 2 terminada (o restaurar AkilFlow_Fase2.bak).
   Ejecutar completo con F5. Al final crea C:\AkilFlow\AkilFlow_Fase3.bak
   Todo se guarda en C:\AkilFlow\ (las carpetas se crean solas).
   Usar SQL Server Developer: Express no permite backups cifrados.
   ========================================================= */
USE master;
GO

EXEC xp_create_subdir 'C:\AkilFlow\Auditoria';
EXEC xp_create_subdir 'C:\AkilFlow\XEvents';
EXEC xp_create_subdir 'C:\AkilFlow\Backups';
GO

-- Si ya existían de una prueba anterior, los borramos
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
IF EXISTS (SELECT * FROM sys.server_event_sessions WHERE name = 'XE_Consultas_Lentas')
    DROP EVENT SESSION XE_Consultas_Lentas ON SERVER;
GO

/* ---------------------------------------------------------
   1. AUDITORÍA (SQL Server Audit)
   El "Server Audit" dice DÓNDE se guarda la bitácora.
   Las "Specifications" dicen QUÉ se registra.
   --------------------------------------------------------- */
CREATE SERVER AUDIT Audit_AkilFlow
TO FILE (FILEPATH = 'C:\AkilFlow\Auditoria\');
GO
ALTER SERVER AUDIT Audit_AkilFlow WITH (STATE = ON);
GO

-- A nivel de servidor: inicios de sesión fallidos y cambios de permisos
CREATE SERVER AUDIT SPECIFICATION Audit_Servidor_AkilFlow
FOR SERVER AUDIT Audit_AkilFlow
    ADD (FAILED_LOGIN_GROUP),
    ADD (SERVER_PERMISSION_CHANGE_GROUP)
WITH (STATE = ON);
GO

-- A nivel de base: quién lee o modifica encomiendas y viajes
USE AkilFlow;
GO
CREATE DATABASE AUDIT SPECIFICATION Audit_Base_AkilFlow
FOR SERVER AUDIT Audit_AkilFlow
    ADD (SELECT, INSERT, UPDATE, DELETE ON dbo.encomiendas BY public),
    ADD (INSERT, UPDATE, DELETE ON dbo.viajes BY public),
    ADD (DATABASE_PERMISSION_CHANGE_GROUP)
WITH (STATE = ON);
GO

/* ---------------------------------------------------------
   2. EXTENDED EVENTS: guardar las consultas que tardan más de 2 segundos
   (duration se mide en microsegundos: 2 000 000 = 2 s)
   --------------------------------------------------------- */
USE master;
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

/* ---------------------------------------------------------
   3. PLAN DE RESPALDOS (DRP)
   - RECOVERY FULL: guarda todo en el log y permite backups de LOG.
   - Certificado en master para CIFRAR los backups.
   - Estrategia: FULL semanal, DIFF diario, LOG cada 15 min
     (se prueba en 2_Consultas_Fase3.sql).
   --------------------------------------------------------- */
ALTER DATABASE AkilFlow SET RECOVERY FULL;
GO

IF NOT EXISTS (SELECT * FROM sys.symmetric_keys WHERE name = '##MS_DatabaseMasterKey##')
    CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'Akil#MasterServidor2026';
GO
IF NOT EXISTS (SELECT * FROM sys.certificates WHERE name = 'cert_backup')
BEGIN
    CREATE CERTIFICATE cert_backup WITH SUBJECT = 'Certificado para cifrar los backups';

    -- Copia del certificado: sin él no se puede restaurar un backup cifrado en otro servidor
    BACKUP CERTIFICATE cert_backup
    TO FILE = 'C:\AkilFlow\Backups\cert_backup.cer'
    WITH PRIVATE KEY (FILE = 'C:\AkilFlow\Backups\cert_backup.pvk',
                      ENCRYPTION BY PASSWORD = 'Akil#Certificado2026');
END
GO

PRINT 'FASE 3 TERMINADA: auditoría, Extended Events, RECOVERY FULL y certificado de backups.';
GO

/* ---------------------------------------------------------
   BACKUP DE LA FASE 3: guarda la base tal como quedó en esta fase.
   Se restaura con 3_Restaurar_Fase3.sql
   --------------------------------------------------------- */
USE master;
GO
EXEC xp_create_subdir 'C:\AkilFlow';
BACKUP DATABASE AkilFlow TO DISK = 'C:\AkilFlow\AkilFlow_Fase3.bak'
WITH FORMAT, INIT, CHECKSUM;
GO
