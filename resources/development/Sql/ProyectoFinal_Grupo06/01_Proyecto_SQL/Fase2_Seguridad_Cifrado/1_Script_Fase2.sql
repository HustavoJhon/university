/* =========================================================
   PROYECTO FINAL BD2 - GRUPO 6 - Transportes Akil S.A.C.
   FASE 2: Seguridad (logins, usuarios, roles) y cifrado AES_256
   ---------------------------------------------------------
   Requisito: base AkilFlow de la Fase 1 (o restaurar AkilFlow_Fase1.bak).
   Ejecutar completo con F5. Al final crea C:\AkilFlow\AkilFlow_Fase2.bak
   Para entrar con estos logins en SSMS la instancia debe estar en
   modo de autenticación MIXTO (SQL Server y Windows).
   ========================================================= */

/* ---------------------------------------------------------
   1. CAPA 1: LOGINS (entrar al servidor) -> se guardan en master
   --------------------------------------------------------- */
USE master;
GO

IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'login_operador')
    CREATE LOGIN login_operador   WITH PASSWORD = 'Akil#Operador2026',   CHECK_EXPIRATION = OFF;
IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'login_supervisor')
    CREATE LOGIN login_supervisor WITH PASSWORD = 'Akil#Supervisor2026', CHECK_EXPIRATION = OFF;
IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'login_auditor')
    CREATE LOGIN login_auditor    WITH PASSWORD = 'Akil#Auditor2026',    CHECK_EXPIRATION = OFF;
GO

/* ---------------------------------------------------------
   2. CAPA 2: USUARIOS (entrar a la base) -> se guardan en AkilFlow
   --------------------------------------------------------- */
USE AkilFlow;
GO

CREATE USER usr_operador   FOR LOGIN login_operador;
CREATE USER usr_supervisor FOR LOGIN login_supervisor;
CREATE USER usr_auditor    FOR LOGIN login_auditor;
GO

/* ---------------------------------------------------------
   3. CIFRADO: Clave maestra -> Certificado -> Llave simétrica AES_256
   --------------------------------------------------------- */
CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'Akil#ClaveMaestra2026';

CREATE CERTIFICATE cert_akilflow
    WITH SUBJECT = 'Certificado para cifrar datos personales';

CREATE SYMMETRIC KEY llave_akilflow
    WITH ALGORITHM = AES_256
    ENCRYPTION BY CERTIFICATE cert_akilflow;
GO

-- Columnas nuevas para guardar el dato cifrado (VARBINARY)
ALTER TABLE encomiendas ADD dni_cifrado      VARBINARY(256);
ALTER TABLE encomiendas ADD telefono_cifrado VARBINARY(256);
GO

-- Copiamos los datos cifrándolos
OPEN SYMMETRIC KEY llave_akilflow DECRYPTION BY CERTIFICATE cert_akilflow;

UPDATE encomiendas
SET dni_cifrado      = ENCRYPTBYKEY(KEY_GUID('llave_akilflow'), dni_remitente),
    telefono_cifrado = ENCRYPTBYKEY(KEY_GUID('llave_akilflow'), telefono_destinatario);

CLOSE SYMMETRIC KEY llave_akilflow;
GO

-- Borramos las columnas en texto plano: ya nadie puede leer el DNI sin la llave
ALTER TABLE encomiendas DROP COLUMN dni_remitente;
ALTER TABLE encomiendas DROP COLUMN telefono_destinatario;
GO

/* ---------------------------------------------------------
   4. ROLES (RBAC) con GRANT y DENY
   --------------------------------------------------------- */

-- OPERADOR: registra viajes y encomiendas, nunca borra
CREATE ROLE rol_operador;
GRANT SELECT ON sucursales  TO rol_operador;
GRANT SELECT ON rutas       TO rol_operador;
GRANT SELECT ON vehiculos   TO rol_operador;
GRANT SELECT ON conductores TO rol_operador;
GRANT SELECT, INSERT, UPDATE ON viajes      TO rol_operador;
GRANT SELECT, INSERT, UPDATE ON encomiendas TO rol_operador;
DENY  DELETE ON SCHEMA::dbo TO rol_operador;

-- SUPERVISOR: lee todo y puede descifrar los datos personales, pero no modifica
CREATE ROLE rol_supervisor;
GRANT SELECT ON SCHEMA::dbo TO rol_supervisor;
GRANT CONTROL ON CERTIFICATE::cert_akilflow TO rol_supervisor;
GRANT VIEW DEFINITION ON SYMMETRIC KEY::llave_akilflow TO rol_supervisor;
DENY  INSERT, UPDATE, DELETE ON SCHEMA::dbo TO rol_supervisor;

-- AUDITOR: revisa la operación, pero no ve encomiendas ni el DNI de los conductores
CREATE ROLE rol_auditor;
GRANT SELECT ON sucursales  TO rol_auditor;
GRANT SELECT ON rutas       TO rol_auditor;
GRANT SELECT ON vehiculos   TO rol_auditor;
GRANT SELECT ON viajes      TO rol_auditor;
GRANT SELECT ON conductores TO rol_auditor;
DENY  SELECT ON conductores (dni) TO rol_auditor;     -- permiso a nivel de columna
DENY  SELECT ON encomiendas TO rol_auditor;
GO

-- Asignamos cada usuario a su rol
ALTER ROLE rol_operador   ADD MEMBER usr_operador;
ALTER ROLE rol_supervisor ADD MEMBER usr_supervisor;
ALTER ROLE rol_auditor    ADD MEMBER usr_auditor;
GO

PRINT 'FASE 2 TERMINADA: 3 logins, 3 usuarios, 3 roles y datos personales cifrados con AES_256.';
GO

/* ---------------------------------------------------------
   BACKUP DE LA FASE 2: guarda la base tal como quedó en esta fase.
   Se restaura con 3_Restaurar_Fase2.sql
   --------------------------------------------------------- */
USE master;
GO
EXEC xp_create_subdir 'C:\AkilFlow';
BACKUP DATABASE AkilFlow TO DISK = 'C:\AkilFlow\AkilFlow_Fase2.bak'
WITH FORMAT, INIT, CHECKSUM;
GO
