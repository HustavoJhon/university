/* =========================================================
   PROYECTO FINAL BD2 - GRUPO 6 - Transportes Akil S.A.C.
   FASE 1: Base de datos, tablas (3FN), datos e índices
   ---------------------------------------------------------
   Ejecutar completo con F5. Al final crea C:\AkilFlow\AkilFlow_Fase1.bak
   ========================================================= */

USE master;
GO

-- Si la base ya existe la borramos para empezar de cero
IF DB_ID('AkilFlow') IS NOT NULL
BEGIN
    ALTER DATABASE AkilFlow SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE AkilFlow;
END
GO

CREATE DATABASE AkilFlow;
GO

USE AkilFlow;
GO

/* ---------------------------------------------------------
   1. TABLAS
   sucursales 1--N conductores
   sucursales 1--N rutas (origen y destino)
   rutas, vehiculos, conductores 1--N viajes
   viajes 1--N encomiendas
   --------------------------------------------------------- */

CREATE TABLE sucursales (
    sucursal_id  INT IDENTITY(1,1) PRIMARY KEY,
    codigo       CHAR(3)      NOT NULL UNIQUE,
    nombre       VARCHAR(60)  NOT NULL,
    ciudad       VARCHAR(40)  NOT NULL,
    departamento VARCHAR(40)  NOT NULL
);

CREATE TABLE vehiculos (
    vehiculo_id   INT IDENTITY(1,1) PRIMARY KEY,
    placa         VARCHAR(10)  NOT NULL UNIQUE,
    marca         VARCHAR(30)  NOT NULL,
    tipo          VARCHAR(10)  NOT NULL CHECK (tipo IN ('camion', 'furgon')),
    capacidad_kg  DECIMAL(8,2) NOT NULL CHECK (capacidad_kg > 0)
);

CREATE TABLE conductores (
    conductor_id INT IDENTITY(1,1) PRIMARY KEY,
    sucursal_id  INT          NOT NULL FOREIGN KEY REFERENCES sucursales(sucursal_id),
    nombre       VARCHAR(80)  NOT NULL,
    dni          CHAR(8)      NOT NULL UNIQUE,
    licencia     VARCHAR(10)  NOT NULL
);

CREATE TABLE rutas (
    ruta_id      INT IDENTITY(1,1) PRIMARY KEY,
    codigo       CHAR(7)      NOT NULL UNIQUE,          -- ej. JAE-CIX
    origen_id    INT          NOT NULL FOREIGN KEY REFERENCES sucursales(sucursal_id),
    destino_id   INT          NOT NULL FOREIGN KEY REFERENCES sucursales(sucursal_id),
    distancia_km DECIMAL(6,1) NOT NULL CHECK (distancia_km > 0),
    tarifa_kg    DECIMAL(5,2) NOT NULL CHECK (tarifa_kg > 0),
    CHECK (origen_id <> destino_id)
);

CREATE TABLE viajes (
    viaje_id     INT IDENTITY(1,1) PRIMARY KEY,
    ruta_id      INT          NOT NULL FOREIGN KEY REFERENCES rutas(ruta_id),
    vehiculo_id  INT          NOT NULL FOREIGN KEY REFERENCES vehiculos(vehiculo_id),
    conductor_id INT          NOT NULL FOREIGN KEY REFERENCES conductores(conductor_id),
    fecha_salida DATE         NOT NULL,
    estado       VARCHAR(12)  NOT NULL DEFAULT 'programado'
                 CHECK (estado IN ('programado', 'completado', 'cancelado'))
);

-- dni_remitente y telefono_destinatario son datos personales:
-- en la Fase 2 se cifran con AES_256.
CREATE TABLE encomiendas (
    encomienda_id         INT IDENTITY(1,1) PRIMARY KEY,
    codigo                VARCHAR(10)  NOT NULL UNIQUE,
    viaje_id              INT          NOT NULL FOREIGN KEY REFERENCES viajes(viaje_id),
    remitente             VARCHAR(80)  NOT NULL,
    dni_remitente         CHAR(8)      NOT NULL,
    destinatario          VARCHAR(80)  NOT NULL,
    telefono_destinatario CHAR(9)      NOT NULL,
    peso_kg               DECIMAL(8,2) NOT NULL CHECK (peso_kg > 0),
    precio                DECIMAL(8,2) NOT NULL CHECK (precio >= 0),
    fecha_registro        DATE         NOT NULL DEFAULT GETDATE(),
    estado                VARCHAR(12)  NOT NULL DEFAULT 'recibida'
                          CHECK (estado IN ('recibida', 'en_transito', 'entregada'))
);
GO

/* ---------------------------------------------------------
   2. DATOS
   --------------------------------------------------------- */

INSERT INTO sucursales (codigo, nombre, ciudad, departamento) VALUES
('JAE', 'Agencia Jaén',         'Jaén',         'Cajamarca'),
('CIX', 'Agencia Chiclayo',     'Chiclayo',     'Lambayeque'),
('BGR', 'Agencia Bagua Grande', 'Bagua Grande', 'Amazonas'),
('CHA', 'Agencia Chachapoyas',  'Chachapoyas',  'Amazonas'),
('TPP', 'Agencia Tarapoto',     'Tarapoto',     'San Martín');

INSERT INTO vehiculos (placa, marca, tipo, capacidad_kg) VALUES
('M1A-701', 'Volvo',    'camion', 12000),
('M1A-702', 'Scania',   'camion', 15000),
('M2B-301', 'Hino',     'furgon',  4000),
('M2B-302', 'Isuzu',    'furgon',  3500),
('M3C-110', 'Mercedes', 'camion', 10000),
('M3C-111', 'Foton',    'furgon',  3000);

INSERT INTO conductores (sucursal_id, nombre, dni, licencia) VALUES
(1, 'Carlos Huamán Tineo',       '45678912', 'A-IIIc'),
(2, 'José Vásquez Correa',       '41236547', 'A-IIIc'),
(3, 'Wilmer Tapia Guevara',      '47851236', 'A-IIIb'),
(4, 'Juan Mendoza Culqui',       '43215698', 'A-IIIb'),
(5, 'Edwin Rojas Pizarro',       '46325871', 'A-IIIc'),
(1, 'Luis Fernández Del Águila', '42587413', 'A-IIIb');

INSERT INTO rutas (codigo, origen_id, destino_id, distancia_km, tarifa_kg) VALUES
('JAE-CIX', 1, 2, 290, 0.55),
('CIX-JAE', 2, 1, 290, 0.55),
('JAE-BGR', 1, 3,  75, 0.30),
('BGR-JAE', 3, 1,  75, 0.30),
('BGR-CHA', 3, 4, 110, 0.40),
('CHA-BGR', 4, 3, 110, 0.40),
('JAE-TPP', 1, 5, 420, 0.70),
('TPP-JAE', 5, 1, 420, 0.70);
GO

-- Un viaje por día desde el 01/01/2025 hasta el 30/11/2026.
-- Usamos el contador @i con % (módulo) para rotar ruta, vehículo y conductor.
DECLARE @fecha DATE = '2025-01-01';
DECLARE @i INT = 0;

WHILE @fecha <= '2026-11-30'
BEGIN
    INSERT INTO viajes (ruta_id, vehiculo_id, conductor_id, fecha_salida, estado)
    VALUES (@i % 8 + 1, @i % 6 + 1, @i % 6 + 1, @fecha,
            CASE WHEN @fecha < '2026-11-25' THEN 'completado' ELSE 'programado' END);

    SET @i = @i + 1;
    SET @fecha = DATEADD(DAY, 1, @fecha);
END
GO

-- 10 encomiendas por cada viaje (unas 7000 en total).
-- En mayo-agosto (campaña del café) las encomiendas pesan más.
BEGIN TRANSACTION;

DECLARE @viaje INT = 1;
DECLARE @total_viajes INT = (SELECT COUNT(*) FROM viajes);
DECLARE @n INT = 1;              -- número de encomienda
DECLARE @k INT;
DECLARE @fecha DATE, @tarifa DECIMAL(5,2), @peso DECIMAL(8,2), @estado VARCHAR(12);

WHILE @viaje <= @total_viajes
BEGIN
    SELECT @fecha = v.fecha_salida, @tarifa = r.tarifa_kg,
           @estado = CASE WHEN v.estado = 'completado' THEN 'entregada' ELSE 'recibida' END
    FROM viajes v
    JOIN rutas r ON r.ruta_id = v.ruta_id
    WHERE v.viaje_id = @viaje;

    SET @k = 1;
    WHILE @k <= 10
    BEGIN
        SET @peso = (@n * 7) % 40 + 1;
        IF MONTH(@fecha) BETWEEN 5 AND 8
            SET @peso = @peso + 20;

        INSERT INTO encomiendas (codigo, viaje_id, remitente, dni_remitente, destinatario,
                                 telefono_destinatario, peso_kg, precio, fecha_registro, estado)
        VALUES ('ENC' + RIGHT('000000' + CAST(@n AS VARCHAR(6)), 6),
                @viaje,
                CHOOSE(@n % 5 + 1, 'María Díaz', 'Pedro Ruiz', 'Rosa Chávez', 'Jorge Silva', 'Ana Torres'),
                CAST(40000000 + @n AS CHAR(8)),
                CHOOSE(@n % 4 + 1, 'Café Jaén SAC', 'Comercial Norte', 'Luis Pérez', 'Bodega Amazonas'),
                '9' + RIGHT('00000000' + CAST(@n * 13 AS VARCHAR(8)), 8),
                @peso,
                @peso * @tarifa,
                @fecha,
                @estado);

        SET @n = @n + 1;
        SET @k = @k + 1;
    END

    SET @viaje = @viaje + 1;
END

COMMIT;
GO

/* ---------------------------------------------------------
   3. ÍNDICES
   - Cada PRIMARY KEY ya creó un índice CLÚSTER (ordena la tabla).
   - Creamos índices NO CLÚSTER en las columnas que más se buscan.
   --------------------------------------------------------- */

CREATE NONCLUSTERED INDEX IX_viajes_ruta        ON viajes (ruta_id);
CREATE NONCLUSTERED INDEX IX_viajes_fecha       ON viajes (fecha_salida);
CREATE NONCLUSTERED INDEX IX_encomiendas_viaje  ON encomiendas (viaje_id);

-- Índice "que cubre" la consulta de encomiendas por fecha (ver 2_Consultas_Fase1.sql)
CREATE NONCLUSTERED INDEX IX_encomiendas_fecha
    ON encomiendas (fecha_registro)
    INCLUDE (peso_kg, precio);
GO

PRINT 'FASE 1 TERMINADA: 6 tablas, datos e índices creados.';
SELECT 'sucursales' AS tabla, COUNT(*) AS filas FROM sucursales
UNION ALL SELECT 'vehiculos',   COUNT(*) FROM vehiculos
UNION ALL SELECT 'conductores', COUNT(*) FROM conductores
UNION ALL SELECT 'rutas',       COUNT(*) FROM rutas
UNION ALL SELECT 'viajes',      COUNT(*) FROM viajes
UNION ALL SELECT 'encomiendas', COUNT(*) FROM encomiendas;
GO

/* ---------------------------------------------------------
   BACKUP DE LA FASE 1: guarda la base tal como quedó en esta fase.
   Se restaura con 3_Restaurar_Fase1.sql
   --------------------------------------------------------- */
USE master;
GO
EXEC xp_create_subdir 'C:\AkilFlow';
BACKUP DATABASE AkilFlow TO DISK = 'C:\AkilFlow\AkilFlow_Fase1.bak'
WITH FORMAT, INIT, CHECKSUM;
GO
