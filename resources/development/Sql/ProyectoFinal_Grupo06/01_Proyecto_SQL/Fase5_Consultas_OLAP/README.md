# Fase 5 — Consultas OLAP y seguridad del analista BI

**Archivo:** `Consultas_Fase5.sql` · **Base:** `dwh_AkilFlow` · **Criterio 5** de la rúbrica

Antes: haber ejecutado `Restaurar_Proyecto.sql`. Todas las consultas usan la vista
`vw_reporte_encomiendas`, que une la tabla de hechos con sus 4 dimensiones; es la que se conectaría a
Power BI o Excel.

Los montos de abajo son de una base recién restaurada en la que **ya se ejecutó la Fase 4**
(6 993 encomiendas, S/ 93 927.25). Si no la ejecutaste, cambian un poco.

## Bloques

| # | Operación | Qué hace | Qué vas a ver |
|---|---|---|---|
| 1 | `ROLLUP` | Ingresos por año → trimestre, con subtotales | Las filas con `NULL` son subtotales: `2025 NULL` es el total de 2025 (S/ 48 384.00) y `NULL NULL` el total general (S/ 93 927.25). Los trimestres 2 y 3 son los más altos (campaña del café) |
| 2 | `ROLLUP` (drill-down) | Departamento → sucursal | Ingresos de cada sucursal, `Subtotal` por departamento y `TOTAL GENERAL`. Cajamarca (Jaén) lidera con S/ 36 118.25 |
| 3 | `CUBE` | Tipo de vehículo × temporada, **todas** las combinaciones | 9 filas: camión y furgón, cada uno en campaña del café, normal y "(todas)", más el total |
| 4 | `RANK()` | Ranking de rutas por ingresos | 8 rutas con su `puesto`: 1.° TPP-JAE (S/ 17 433.50), último JAE-BGR (S/ 7 008.00) |
| 5 | `LAG()` y `SUM() OVER` | Mes a mes: ingreso, mes anterior, diferencia y acumulado del año | 24 meses. En mayo se ve el salto de la campaña del café (+S/ 3 055) y en septiembre la caída. El acumulado se reinicia cada enero |
| 6 | `ROW_NUMBER()` | La mejor ruta de cada sucursal | 5 filas, una por sucursal (ej. JAÉN → JAE-TPP) |
| 7 | **Slice** | Corta el cubo en una sola sucursal (Jaén) | 2 filas, 2025 y 2026, con encomiendas e ingresos de Jaén |
| 8 | **Dice** | Subcubo: Jaén y Bagua Grande × campaña del café × solo camiones | 4 filas (2 sucursales × 2 años) con kilos e ingresos |
| 9 | Seguridad | Pruebas como `usr_analista` | Ve la vista (5 filas). Al intentar leer el staging o ejecutar el ETL: `Analista: The SELECT permission was denied...` y `The EXECUTE permission was denied...` |

## Probar entrando con el login del analista (opcional)

Con la instancia en modo mixto: `login_analista` / `Akil#Analista2026`, base `dwh_AkilFlow`.
Puede hacer `SELECT * FROM vw_reporte_encomiendas`, pero no `SELECT * FROM stg_encomiendas`.
