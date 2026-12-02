/* =========================================================
   RESTAURAR LA BASE TAL COMO QUEDA AL TERMINAR LA FASE 1
   1. Copiar AkilFlow_Fase1.bak en C:\AkilFlow\
      (si sale "Access is denied", copiarlo en la carpeta Backup
       de SQL Server y cambiar @carpeta)
   2. Ejecutar con F5.
   ========================================================= */
USE master;
GO

DECLARE @carpeta NVARCHAR(200) = 'C:\AkilFlow\';   -- <<< carpeta donde está el .bak
DECLARE @datos   NVARCHAR(300) = CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS NVARCHAR(300));
DECLARE @bak     NVARCHAR(300) = @carpeta + 'AkilFlow_Fase1.bak';
DECLARE @mdf     NVARCHAR(300) = @datos + 'AkilFlow.mdf';
DECLARE @ldf     NVARCHAR(300) = @datos + 'AkilFlow_log.ldf';

IF DB_ID('AkilFlow') IS NOT NULL
    ALTER DATABASE AkilFlow SET SINGLE_USER WITH ROLLBACK IMMEDIATE;

-- MOVE indica dónde crear los archivos .mdf y .ldf en esta PC
RESTORE DATABASE AkilFlow FROM DISK = @bak
WITH MOVE 'AkilFlow'     TO @mdf,
     MOVE 'AkilFlow_log' TO @ldf,
     REPLACE, RECOVERY;
GO

-- En la Fase 1 todavía no existe el Data Warehouse
IF DB_ID('AkilFlow_DW') IS NOT NULL
BEGIN
    ALTER DATABASE AkilFlow_DW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE AkilFlow_DW;
END
GO

USE AkilFlow;
SELECT 'Fase 1 restaurada' AS estado,
       (SELECT COUNT(*) FROM viajes)      AS viajes,
       (SELECT COUNT(*) FROM encomiendas) AS encomiendas;
GO
