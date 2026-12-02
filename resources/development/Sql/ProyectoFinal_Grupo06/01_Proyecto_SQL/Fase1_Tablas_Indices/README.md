# Fase 1 — Tablas (3FN), restricciones e índices

**Archivo:** `Consultas_Fase1.sql` · **Base:** `AkilFlowOperaciones` · **Criterio 2** de la rúbrica

Antes: haber ejecutado `Restaurar_Proyecto.sql`. Ejecuta cada bloque seleccionándolo y con F5.

## Modelo

```
sucursales 1──N conductores
sucursales 1──N rutas (origen y destino)
rutas, vehiculos, conductores 1──N viajes
viajes 1──N encomiendas
```

Está en 3FN: la tarifa y la distancia dependen de la **ruta**, no del viaje; la ciudad depende de la
**sucursal**. Ningún dato se repite en otra tabla.

## Bloques

| # | Qué hace | Qué vas a ver |
|---|---|---|
| 1 | Cuenta las filas de cada tabla | 6 tablas: sucursales 5, vehiculos 6, conductores 6, rutas 8, viajes 699, encomiendas 6 990 (6 993 si ya corriste la Fase 4) |
| 2 | Lista las restricciones del modelo | Unas 30 filas con su tipo: `PRIMARY_KEY`, `FOREIGN_KEY`, `UNIQUE`, `CHECK` y `DEFAULT` |
| 3 | Intenta poner un peso negativo | En *Mensajes*: `Error esperado: The UPDATE statement conflicted with the CHECK constraint...`. El CHECK protege los datos |
| 4 | JOIN de 4 tablas: encomiendas e ingresos por ruta | 8 rutas ordenadas por ingresos; la primera es TPP-JAE (Tarapoto → Jaén) con S/ 17 433.50 |
| 5 | Lista los índices | `CLUSTERED`: uno por tabla, lo crea la PK. `NONCLUSTERED`: los que creamos (`IX_viajes_ruta`, `IX_encomiendas_fecha`, ...) |
| 6 | Demo del índice: misma consulta sin y con `IX_encomiendas_fecha` | Ver abajo |

## Demo del índice (bloque 6)

1. Activa **Incluir plan de ejecución real** (Ctrl+M) antes de ejecutar.
2. El bloque borra el índice, ejecuta la consulta, lo vuelve a crear y la ejecuta otra vez.

| | Plan de ejecución | Lecturas lógicas (pestaña *Mensajes*) |
|---|---|---|
| Sin índice | **Clustered Index Scan**: lee toda la tabla | ~347 |
| Con índice | **Index Seek**: va directo a las fechas buscadas | **2** |

El índice es "que cubre" (`INCLUDE (peso_kg, precio)`): tiene todas las columnas que pide la consulta,
así que no necesita volver a la tabla.
