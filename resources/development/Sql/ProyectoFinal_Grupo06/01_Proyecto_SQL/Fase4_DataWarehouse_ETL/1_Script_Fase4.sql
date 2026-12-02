/* =========================================================
   PROYECTO FINAL BD2 - GRUPO 6 - Transportes Akil S.A.C.
   FASE 4: Data Warehouse (esquema estrella) y ETL con MERGE
   ---------------------------------------------------------
   Requisito: Fase 3 terminada (o restaurar AkilFlow_Fase3.bak).
   Ejecutar completo con F5. Al final crea C:\AkilFlow\AkilFlow_Fase4.bak
   Grano de la tabla de hechos: 1 fila = 1 encomienda.
   ========================================================= */
USE master;
GO

IF DB_ID('AkilFlow_DW') IS NOT NULL
BEGIN
    ALTER DATABASE AkilFlow_DW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE AkilFlow_DW;
END
GO

CREATE DATABASE AkilFlow_DW;
GO
USE AkilFlow_DW;
GO

/* ---------------------------------------------------------
   1. STAGING: copia "cruda" de los datos que vienen de AkilFlow
   --------------------------------------------------------- */
CREATE TABLE stg_encomiendas (
    encomienda_id  INT,
    fecha_registro DATE,
    ruta_id        INT,
    origen_id      INT,
    vehiculo_id    INT,
    peso_kg        DECIMAL(8,2),
    precio         DECIMAL(8,2),
    estado         VARCHAR(12)
);

-- Bitácora de cada ejecución del ETL
CREATE TABLE etl_log (
    log_id      INT IDENTITY(1,1) PRIMARY KEY,
    fecha       DATETIME DEFAULT GETDATE(),
    filas_stg   INT,
    filas_fact  INT
);

/* ---------------------------------------------------------
   2. DIMENSIONES (con clave subrogada SK = IDENTITY propio del DW)
   --------------------------------------------------------- */
CREATE TABLE dim_tiempo (
    sk_tiempo   INT PRIMARY KEY,          -- formato AAAAMMDD, ej. 20261130
    fecha       DATE NOT NULL,
    anio        INT  NOT NULL,
    trimestre   INT  NOT NULL,
    mes         INT  NOT NULL,
    nombre_mes  VARCHAR(12) NOT NULL,
    temporada   VARCHAR(20) NOT NULL      -- campaña del café (may-ago) o normal
);

CREATE TABLE dim_sucursal (
    sk_sucursal  INT IDENTITY(1,1) PRIMARY KEY,
    sucursal_id  INT NOT NULL,            -- clave del sistema origen (OLTP)
    nombre       VARCHAR(60) NOT NULL,
    ciudad       VARCHAR(40) NOT NULL,
    departamento VARCHAR(40) NOT NULL
);

CREATE TABLE dim_ruta (
    sk_ruta      INT IDENTITY(1,1) PRIMARY KEY,
    ruta_id      INT NOT NULL,
    codigo       CHAR(7) NOT NULL,
    origen       VARCHAR(40) NOT NULL,
    destino      VARCHAR(40) NOT NULL,
    distancia_km DECIMAL(6,1) NOT NULL
);

CREATE TABLE dim_vehiculo (
    sk_vehiculo  INT IDENTITY(1,1) PRIMARY KEY,
    vehiculo_id  INT NOT NULL,
    placa        VARCHAR(10) NOT NULL,
    marca        VARCHAR(30) NOT NULL,
    tipo         VARCHAR(10) NOT NULL
);

/* ---------------------------------------------------------
   3. TABLA DE HECHOS
   --------------------------------------------------------- */
CREATE TABLE fact_encomiendas (
    fact_id       INT IDENTITY(1,1) PRIMARY KEY,
    encomienda_id INT NOT NULL UNIQUE,    -- para saber si ya se cargó
    sk_tiempo     INT NOT NULL FOREIGN KEY REFERENCES dim_tiempo(sk_tiempo),
    sk_sucursal   INT NOT NULL FOREIGN KEY REFERENCES dim_sucursal(sk_sucursal),
    sk_ruta       INT NOT NULL FOREIGN KEY REFERENCES dim_ruta(sk_ruta),
    sk_vehiculo   INT NOT NULL FOREIGN KEY REFERENCES dim_vehiculo(sk_vehiculo),
    estado        VARCHAR(12)  NOT NULL,
    peso_kg       DECIMAL(8,2) NOT NULL,  -- medidas
    precio        DECIMAL(8,2) NOT NULL
);

CREATE INDEX IX_fact_tiempo ON fact_encomiendas (sk_tiempo);
CREATE INDEX IX_fact_ruta   ON fact_encomiendas (sk_ruta);
GO

-- dim_tiempo se llena una sola vez con todos los días de 2025 a 2027
SET DATEFIRST 1;
SET LANGUAGE Spanish;
DECLARE @f DATE = '2025-01-01';
WHILE @f <= '2027-12-31'
BEGIN
    INSERT INTO dim_tiempo VALUES (
        YEAR(@f) * 10000 + MONTH(@f) * 100 + DAY(@f),
        @f, YEAR(@f), DATEPART(QUARTER, @f), MONTH(@f), DATENAME(MONTH, @f),
        CASE WHEN MONTH(@f) BETWEEN 5 AND 8 THEN 'Campaña café' ELSE 'Normal' END);
    SET @f = DATEADD(DAY, 1, @f);
END
SET LANGUAGE us_english;
GO

/* ---------------------------------------------------------
   4. PROCEDIMIENTO ETL
   E = Extract: copiar de AkilFlow a staging
   T = Transform: limpiar (TRIM, UPPER) y buscar las SK
   L = Load: MERGE inserta lo nuevo y actualiza lo que cambió
   Se puede ejecutar muchas veces: solo carga lo nuevo (incremental).
   --------------------------------------------------------- */
CREATE PROCEDURE sp_etl_encomiendas
AS
BEGIN
    SET NOCOUNT ON;

    -- EXTRACT
    TRUNCATE TABLE stg_encomiendas;

    INSERT INTO stg_encomiendas
    SELECT e.encomienda_id, e.fecha_registro, v.ruta_id, r.origen_id, v.vehiculo_id,
           e.peso_kg, e.precio, e.estado
    FROM AkilFlow.dbo.encomiendas e
    JOIN AkilFlow.dbo.viajes v ON v.viaje_id = e.viaje_id
    JOIN AkilFlow.dbo.rutas  r ON r.ruta_id  = v.ruta_id;

    -- Limpieza: quitamos filas con datos inválidos
    DELETE FROM stg_encomiendas WHERE peso_kg <= 0 OR precio < 0 OR fecha_registro IS NULL;

    -- DIMENSIONES con MERGE
    MERGE dim_sucursal AS d
    USING (SELECT sucursal_id, TRIM(nombre) AS nombre, UPPER(TRIM(ciudad)) AS ciudad, departamento
           FROM AkilFlow.dbo.sucursales) AS o
    ON d.sucursal_id = o.sucursal_id
    WHEN MATCHED AND (d.nombre <> o.nombre OR d.ciudad <> o.ciudad) THEN
        UPDATE SET d.nombre = o.nombre, d.ciudad = o.ciudad, d.departamento = o.departamento
    WHEN NOT MATCHED THEN
        INSERT (sucursal_id, nombre, ciudad, departamento)
        VALUES (o.sucursal_id, o.nombre, o.ciudad, o.departamento);

    MERGE dim_ruta AS d
    USING (SELECT r.ruta_id, r.codigo, UPPER(so.ciudad) AS origen, UPPER(sd.ciudad) AS destino, r.distancia_km
           FROM AkilFlow.dbo.rutas r
           JOIN AkilFlow.dbo.sucursales so ON so.sucursal_id = r.origen_id
           JOIN AkilFlow.dbo.sucursales sd ON sd.sucursal_id = r.destino_id) AS o
    ON d.ruta_id = o.ruta_id
    WHEN MATCHED AND d.distancia_km <> o.distancia_km THEN
        UPDATE SET d.distancia_km = o.distancia_km
    WHEN NOT MATCHED THEN
        INSERT (ruta_id, codigo, origen, destino, distancia_km)
        VALUES (o.ruta_id, o.codigo, o.origen, o.destino, o.distancia_km);

    MERGE dim_vehiculo AS d
    USING (SELECT vehiculo_id, placa, marca, tipo FROM AkilFlow.dbo.vehiculos) AS o
    ON d.vehiculo_id = o.vehiculo_id
    WHEN MATCHED AND (d.marca <> o.marca OR d.tipo <> o.tipo) THEN
        UPDATE SET d.marca = o.marca, d.tipo = o.tipo
    WHEN NOT MATCHED THEN
        INSERT (vehiculo_id, placa, marca, tipo) VALUES (o.vehiculo_id, o.placa, o.marca, o.tipo);

    -- HECHOS con MERGE (cambiamos las claves del OLTP por las SK del DW)
    MERGE fact_encomiendas AS f
    USING (SELECT s.encomienda_id,
                  YEAR(s.fecha_registro) * 10000 + MONTH(s.fecha_registro) * 100 + DAY(s.fecha_registro) AS sk_tiempo,
                  ds.sk_sucursal, dr.sk_ruta, dv.sk_vehiculo,
                  s.estado, s.peso_kg, s.precio
           FROM stg_encomiendas s
           JOIN dim_sucursal ds ON ds.sucursal_id = s.origen_id
           JOIN dim_ruta     dr ON dr.ruta_id     = s.ruta_id
           JOIN dim_vehiculo dv ON dv.vehiculo_id = s.vehiculo_id) AS o
    ON f.encomienda_id = o.encomienda_id
    WHEN MATCHED AND (f.estado <> o.estado OR f.precio <> o.precio) THEN
        UPDATE SET f.estado = o.estado, f.precio = o.precio, f.peso_kg = o.peso_kg
    WHEN NOT MATCHED THEN
        INSERT (encomienda_id, sk_tiempo, sk_sucursal, sk_ruta, sk_vehiculo, estado, peso_kg, precio)
        VALUES (o.encomienda_id, o.sk_tiempo, o.sk_sucursal, o.sk_ruta, o.sk_vehiculo, o.estado, o.peso_kg, o.precio);

    INSERT INTO etl_log (filas_stg, filas_fact)
    VALUES ((SELECT COUNT(*) FROM stg_encomiendas), (SELECT COUNT(*) FROM fact_encomiendas));
END
GO

/* ---------------------------------------------------------
   5. PRIMERA CARGA
   --------------------------------------------------------- */
EXEC sp_etl_encomiendas;
GO

PRINT 'FASE 4 TERMINADA: Data Warehouse AkilFlow_DW cargado.';
SELECT * FROM etl_log;
GO

/* ---------------------------------------------------------
   BACKUP DE LA FASE 4: guarda la base tal como quedó en esta fase.
   Se restaura con 3_Restaurar_Fase4.sql
   --------------------------------------------------------- */
USE master;
GO
EXEC xp_create_subdir 'C:\AkilFlow';
BACKUP DATABASE AkilFlow TO DISK = 'C:\AkilFlow\AkilFlow_Fase4.bak'
WITH FORMAT, INIT, CHECKSUM;
BACKUP DATABASE AkilFlow_DW TO DISK = 'C:\AkilFlow\AkilFlow_DW_Fase4.bak'
WITH FORMAT, INIT, CHECKSUM;
GO
