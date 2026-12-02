# Proyecto Final BD2 — Grupo 6 · Transportes Akil S.A.C.

Base de datos de una empresa de transporte de encomiendas, construida en **5 fases** y entregada
en **dos respaldos**, igual que antes:

- `AkilFlowOperaciones.bak`: base de operaciones (OLTP), Fases 1 a 3.
- `dwh_AkilFlow.bak`: Data Warehouse, Fases 4 y 5.

Todo está en `01_Proyecto_SQL/`:

| Archivo | Para qué sirve |
|---|---|
| `FaseN_.../1_Script_FaseN.sql` | Construye esa fase (código fuente) |
| `FaseN_.../2_Consultas_FaseN.sql` | Consultas para mostrar esa fase en la exposición |
| `Generar_Backups.sql` | Crea los dos `.bak` en `C:\AkilFlow\` |
| `Restaurar_Proyecto.sql` | Restaura los dos `.bak` en otra PC (el aula) |
| `AkilFlowOperaciones.bak` · `dwh_AkilFlow.bak` | Los respaldos de entrega |

| Fase | Carpeta | Tema (criterio de la rúbrica) |
|---|---|---|
| 1 | `Fase1_Tablas_Indices` | 6 tablas en 3FN, PK/FK/CHECK, datos e índices clúster / no clúster |
| 2 | `Fase2_Seguridad_Cifrado` | Logins y usuarios (2 capas), 3 roles con GRANT/DENY/REVOKE, cifrado AES_256 |
| 3 | `Fase3_Auditoria_Backups` | SQL Server Audit, Extended Events (> 2 s), backups FULL/DIFF/LOG cifrados y restauración |
| 4 | `Fase4_DataWarehouse_ETL` | Data Warehouse `dwh_AkilFlow` en estrella (staging, 4 dimensiones, hechos) y ETL con MERGE |
| 5 | `Fase5_Consultas_OLAP` | Vista para BI, rol analista y consultas ROLLUP, CUBE, RANK, LAG, slice y dice |

## Requisitos

- **SQL Server 2022 Developer** (gratis) + SSMS. Express no sirve: no permite backups cifrados.
- Entrar en SSMS como administrador (autenticación de Windows).
- Para entrar con los logins del proyecto, activar el modo **mixto**: clic derecho en el servidor →
  Propiedades → Seguridad → "Modo de autenticación de SQL Server y Windows" → reiniciar el servicio.

## 1. Generar los `.bak` (una sola vez, en tu PC)

Abrir en SSMS y ejecutar con **F5**, en este orden:

1. `Fase1_Tablas_Indices/1_Script_Fase1.sql`
2. `Fase2_Seguridad_Cifrado/1_Script_Fase2.sql`
3. `Fase3_Auditoria_Backups/1_Script_Fase3.sql`
4. `Fase4_DataWarehouse_ETL/1_Script_Fase4.sql`
5. `Fase5_Consultas_OLAP/1_Script_Fase5.sql`
6. `Generar_Backups.sql`

Copia `C:\AkilFlow\AkilFlowOperaciones.bak` y `C:\AkilFlow\dwh_AkilFlow.bak` a `01_Proyecto_SQL/`
para entregarlos.

## 2. Restaurar (en el aula)

1. Copia los dos `.bak` en `C:\AkilFlow\`.
2. Abre `Restaurar_Proyecto.sql` y ejecútalo con **F5**. Además de restaurar las dos bases,
   vuelve a crear lo que **no viaja dentro de un `.bak`** porque vive en `master`: logins,
   auditoría del servidor, Extended Events y el certificado de backups.
3. Para cada fase, abre su `2_Consultas_FaseN.sql` y ejecútalo por bloques (seleccionar y F5).

Si aparece *"Operating system error 5 (Access is denied)"*, copia los `.bak` en la carpeta `Backup`
de SQL Server (por ejemplo `C:\Program Files\Microsoft SQL Server\MSSQL16.MSSQLSERVER\MSSQL\Backup\`)
y cambia la línea `@carpeta` al inicio de `Restaurar_Proyecto.sql`.

## Credenciales (laboratorio)

| Login | Contraseña | Usuario → Rol | Puede |
|---|---|---|---|
| `login_operador` | `Akil#Operador2026` | `usr_operador` → `rol_operador` | Registrar viajes y encomiendas. No borra y no ve el DNI |
| `login_supervisor` | `Akil#Supervisor2026` | `usr_supervisor` → `rol_supervisor` | Leer todo y descifrar el DNI y el teléfono. No modifica |
| `login_auditor` | `Akil#Auditor2026` | `usr_auditor` → `rol_auditor` | Ver la operación. No ve encomiendas ni el DNI de los conductores |
| `login_analista` | `Akil#Analista2026` | `usr_analista` → `rol_analista` (en `dwh_AkilFlow`) | Leer la vista de reportes. No ve el staging |

Otras contraseñas: clave maestra de la base `Akil#ClaveMaestra2026`, clave maestra de `master`
`Akil#MasterServidor2026`, certificado de backups `Akil#Certificado2026`.

## Otros archivos

- `02_Informe/`, `03_Guion_Exposicion_18min.md` y `05_Presentacion/` son de la versión anterior del
  proyecto. Hay que actualizarlos a esta versión (números de tablas, roles y nombres de scripts).
