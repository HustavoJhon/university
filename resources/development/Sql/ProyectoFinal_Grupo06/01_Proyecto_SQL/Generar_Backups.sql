/* =========================================================
   PROYECTO FINAL BD2 - GRUPO 6 - Transportes Akil S.A.C.
   GENERAR LOS DOS .bak DE ENTREGA
   ---------------------------------------------------------
   Requisito: haber ejecutado 1_Script_Fase1.sql ... 1_Script_Fase5.sql
   Ejecutar con F5. Crea en C:\AkilFlow\ :
       AkilFlowOperaciones.bak  (base de operaciones, Fases 1-3)
       dwh_AkilFlow.bak         (Data Warehouse, Fases 4-5)
   - COPY_ONLY: copia aparte, no altera la cadena FULL/DIFF/LOG de la Fase 3.
   - CHECKSUM : revisa cada página al escribir.
   - Sin cifrar a propósito: la PC del aula no tiene el certificado
     cert_backup. Los DNI y teléfonos igual viajan cifrados con AES_256.
   ========================================================= */
USE master;
GO

EXEC xp_create_subdir 'C:\AkilFlow';
GO

BACKUP DATABASE AkilFlowOperaciones TO DISK = 'C:\AkilFlow\AkilFlowOperaciones.bak'
WITH COPY_ONLY, FORMAT, INIT, CHECKSUM;

BACKUP DATABASE dwh_AkilFlow TO DISK = 'C:\AkilFlow\dwh_AkilFlow.bak'
WITH COPY_ONLY, FORMAT, INIT, CHECKSUM;
GO

-- Comprobamos que los dos archivos se pueden restaurar
RESTORE VERIFYONLY FROM DISK = 'C:\AkilFlow\AkilFlowOperaciones.bak' WITH CHECKSUM;
RESTORE VERIFYONLY FROM DISK = 'C:\AkilFlow\dwh_AkilFlow.bak' WITH CHECKSUM;
GO

PRINT 'Listo: AkilFlowOperaciones.bak y dwh_AkilFlow.bak creados en C:\AkilFlow\';
GO
