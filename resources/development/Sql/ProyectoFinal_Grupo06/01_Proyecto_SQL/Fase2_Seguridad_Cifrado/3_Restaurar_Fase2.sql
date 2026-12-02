/* =========================================================
   RESTAURAR LA BASE TAL COMO QUEDA AL TERMINAR LA FASE 2
   1. Copiar AkilFlow_Fase2.bak en C:\AkilFlow\
   2. Ejecutar con F5.
   ========================================================= */
USE master;
GO

DECLARE @carpeta NVARCHAR(200) = 'C:\AkilFlow\';   -- <<< carpeta donde está el .bak
DECLARE @datos   NVARCHAR(300) = CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS NVARCHAR(300));
DECLARE @bak     NVARCHAR(300) = @carpeta + 'AkilFlow_Fase2.bak';
DECLARE @mdf     NVARCHAR(300) = @datos + 'AkilFlow.mdf';
DECLARE @ldf     NVARCHAR(300) = @datos + 'AkilFlow_log.ldf';

IF DB_ID('AkilFlow') IS NOT NULL
    ALTER DATABASE AkilFlow SET SINGLE_USER WITH ROLLBACK IMMEDIATE;

RESTORE DATABASE AkilFlow FROM DISK = @bak
WITH MOVE 'AkilFlow'     TO @mdf,
     MOVE 'AkilFlow_log' TO @ldf,
     REPLACE, RECOVERY;
GO

IF DB_ID('AkilFlow_DW') IS NOT NULL
BEGIN
    ALTER DATABASE AkilFlow_DW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE AkilFlow_DW;
END
GO

-- Los LOGINS viven en master y NO vienen dentro del .bak: los creamos
IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'login_operador')
    CREATE LOGIN login_operador   WITH PASSWORD = 'Akil#Operador2026',   CHECK_EXPIRATION = OFF;
IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'login_supervisor')
    CREATE LOGIN login_supervisor WITH PASSWORD = 'Akil#Supervisor2026', CHECK_EXPIRATION = OFF;
IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'login_auditor')
    CREATE LOGIN login_auditor    WITH PASSWORD = 'Akil#Auditor2026',    CHECK_EXPIRATION = OFF;
GO

USE AkilFlow;
GO

-- Los USERS sí vienen en el .bak, pero "huérfanos": los unimos a su login
ALTER USER usr_operador   WITH LOGIN = login_operador;
ALTER USER usr_supervisor WITH LOGIN = login_supervisor;
ALTER USER usr_auditor    WITH LOGIN = login_auditor;
GO

-- La clave maestra se abre con su contraseña y se vuelve a proteger
-- con la clave de ESTE servidor (si no, no se puede descifrar)
OPEN MASTER KEY DECRYPTION BY PASSWORD = 'Akil#ClaveMaestra2026';
BEGIN TRY
    ALTER MASTER KEY ADD ENCRYPTION BY SERVICE MASTER KEY;
END TRY
BEGIN CATCH
    PRINT 'La clave maestra ya estaba protegida por este servidor.';
END CATCH;
CLOSE MASTER KEY;
GO

SELECT 'Fase 2 restaurada' AS estado,
       (SELECT COUNT(*) FROM sys.database_principals WHERE name LIKE 'rol_%') AS roles,
       (SELECT COUNT(*) FROM encomiendas WHERE dni_cifrado IS NOT NULL)      AS encomiendas_cifradas;
GO
