/* =========================================================
   FASE 2 - CONSULTAS PARA LA EXPOSICIÓN
   Ejecutar por partes. Las pruebas usan EXECUTE AS USER para
   "hacerse pasar" por cada usuario (REVERT vuelve a ser admin).
   También se puede probar entrando en SSMS con cada login:
     login_operador   / Akil#Operador2026
     login_supervisor / Akil#Supervisor2026
     login_auditor    / Akil#Auditor2026
   ========================================================= */
USE AkilFlowOperaciones;
GO

-- 1. Las dos capas: LOGIN (servidor) -> USER (base) -> ROL
SELECT u.name AS usuario, l.name AS login, r.name AS rol
FROM sys.database_principals u
JOIN sys.server_principals l          ON l.sid = u.sid
JOIN sys.database_role_members m      ON m.member_principal_id = u.principal_id
JOIN sys.database_principals r        ON r.principal_id = m.role_principal_id
WHERE u.name LIKE 'usr_%';

-- 2. Matriz de permisos de cada rol (GRANT / DENY)
SELECT pr.name AS rol, pe.state_desc AS accion, pe.permission_name AS permiso,
       CASE WHEN pe.class = 1 THEN OBJECT_NAME(pe.major_id) ELSE pe.class_desc END AS objeto,
       ISNULL(c.name, '') AS columna
FROM sys.database_permissions pe
JOIN sys.database_principals pr ON pr.principal_id = pe.grantee_principal_id
LEFT JOIN sys.columns c ON c.object_id = pe.major_id AND c.column_id = pe.minor_id
WHERE pr.name LIKE 'rol_%'
ORDER BY rol, accion, objeto;
GO

/* ---------------------------------------------------------
   3. PRUEBAS DEL OPERADOR
   --------------------------------------------------------- */
EXECUTE AS USER = 'usr_operador';
    SELECT USER_NAME() AS soy;

    -- Puede leer viajes
    SELECT TOP 3 * FROM viajes ORDER BY viaje_id DESC;

    -- Ve el DNI cifrado (bytes sin sentido), no tiene permiso sobre la llave
    SELECT TOP 3 codigo, remitente, dni_cifrado FROM encomiendas;

    -- NO puede borrar (DENY DELETE) -> error 229
    BEGIN TRY
        DELETE FROM encomiendas WHERE encomienda_id = 1;
    END TRY
    BEGIN CATCH
        PRINT 'Operador: ' + ERROR_MESSAGE();
    END CATCH;
REVERT;
GO

/* ---------------------------------------------------------
   4. PRUEBAS DEL SUPERVISOR
   --------------------------------------------------------- */
EXECUTE AS USER = 'usr_supervisor';
    SELECT USER_NAME() AS soy;

    -- Puede abrir la llave y ver el DNI y teléfono descifrados
    OPEN SYMMETRIC KEY llave_akilflow DECRYPTION BY CERTIFICATE cert_akilflow;

    SELECT TOP 5 codigo, remitente,
           CONVERT(CHAR(8), DECRYPTBYKEY(dni_cifrado))      AS dni,
           CONVERT(CHAR(9), DECRYPTBYKEY(telefono_cifrado)) AS telefono
    FROM encomiendas;

    CLOSE SYMMETRIC KEY llave_akilflow;

    -- NO puede modificar -> error 229
    BEGIN TRY
        UPDATE viajes SET estado = 'cancelado' WHERE viaje_id = 1;
    END TRY
    BEGIN CATCH
        PRINT 'Supervisor: ' + ERROR_MESSAGE();
    END CATCH;
REVERT;
GO

/* ---------------------------------------------------------
   5. PRUEBAS DEL AUDITOR
   --------------------------------------------------------- */
EXECUTE AS USER = 'usr_auditor';
    SELECT USER_NAME() AS soy;

    -- Puede ver los conductores, pero sin la columna dni
    SELECT conductor_id, nombre, licencia FROM conductores;

    -- Si pide el dni -> error 230 (DENY a nivel de columna)
    BEGIN TRY
        SELECT nombre, dni FROM conductores;
    END TRY
    BEGIN CATCH
        PRINT 'Auditor: ' + ERROR_MESSAGE();
    END CATCH;

    -- NO puede ver encomiendas -> error 229
    BEGIN TRY
        SELECT TOP 1 * FROM encomiendas;
    END TRY
    BEGIN CATCH
        PRINT 'Auditor: ' + ERROR_MESSAGE();
    END CATCH;
REVERT;
GO

/* ---------------------------------------------------------
   6. REVOKE vs DENY
   REVOKE quita un permiso (vuelve a "sin permiso").
   DENY lo prohíbe aunque otro rol se lo dé.
   --------------------------------------------------------- */
REVOKE SELECT ON vehiculos TO rol_auditor;

EXECUTE AS USER = 'usr_auditor';
    BEGIN TRY
        SELECT TOP 1 * FROM vehiculos;
    END TRY
    BEGIN CATCH
        PRINT 'Después del REVOKE: ' + ERROR_MESSAGE();
    END CATCH;
REVERT;

GRANT SELECT ON vehiculos TO rol_auditor;     -- lo devolvemos
GO

-- 7. Sin abrir la llave nadie ve el dato: DECRYPTBYKEY devuelve NULL
SELECT TOP 3 codigo, CONVERT(CHAR(8), DECRYPTBYKEY(dni_cifrado)) AS dni_sin_llave
FROM encomiendas;
GO
