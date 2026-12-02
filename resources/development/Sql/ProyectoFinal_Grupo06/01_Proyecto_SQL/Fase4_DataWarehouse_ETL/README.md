# Fase 4 — Data Warehouse (esquema estrella) y ETL

**Archivo:** `Consultas_Fase4.sql` · **Bases:** `dwh_AkilFlow` y `AkilFlowOperaciones` · **Criterio 5** de la rúbrica

Antes: haber ejecutado `Restaurar_Proyecto.sql`. Ejecuta cada bloque seleccionándolo y con F5.

## Modelo estrella

```
                 dim_tiempo
                     │
dim_sucursal ── fact_encomiendas ── dim_ruta
                     │
                dim_vehiculo
```

- **Grano:** 1 fila de la tabla de hechos = 1 encomienda. Medidas: `peso_kg` y `precio`.
- **Claves subrogadas (SK):** cada dimensión tiene su propio `sk_...` (IDENTITY) y guarda aparte el ID
  del sistema de origen.
- **Staging:** `stg_encomiendas` recibe la copia cruda de los datos antes de transformarlos.
- **ETL:** `sp_etl_encomiendas` extrae a staging, limpia (TRIM, UPPER, quita filas inválidas) y carga
  con **MERGE**: inserta lo nuevo y actualiza lo que cambió.

## Bloques

| # | Qué hace | Qué vas a ver |
|---|---|---|
| 1 | Cuenta las filas de cada tabla del DW | `dim_tiempo` 1 095 (días de 2025 a 2027), `dim_sucursal` 5, `dim_ruta` 8, `dim_vehiculo` 6, `fact_encomiendas` 6 990 |
| 2 | Muestra `dim_ruta` | `sk_ruta` (clave del DW) junto a `ruta_id` (clave del OLTP), con origen y destino en mayúsculas |
| 3 | **Conciliación** OLTP vs DW | Dos filas iguales: `OLTP 6990 93880.50` y `DW 6990 93880.50`. No se perdió ni se duplicó nada |
| 4 | Consulta en estrella (hechos + 4 dimensiones) | Las 10 encomiendas más recientes con fecha, sucursal, ruta, placa, peso y precio |
| 5 | **Carga incremental** | Ver abajo |

## Carga incremental (bloque 5)

1. En `AkilFlowOperaciones` se crea un viaje nuevo con 3 encomiendas (`NUEVA01` a `NUEVA03`). Sus DNI
   se guardan cifrados. También se cambia el estado de `ENC000001` a `en_transito`.
2. Se ejecuta otra vez `sp_etl_encomiendas`.

| Resultado | Qué vas a ver |
|---|---|
| `etl_log` | 2 filas: la carga inicial con 6 990 y la nueva con **6 993** (+3) |
| `fact_encomiendas` id 1 | `estado = en_transito`: el MERGE **actualizó** el cambio |
| Conciliación | `OLTP 6993 93927.25` = `DW 6993 93927.25` |

Si ejecutas el bloque otra vez, no vuelve a insertar las encomiendas `NUEVA` (está protegido) y el
ETL no duplica nada.
