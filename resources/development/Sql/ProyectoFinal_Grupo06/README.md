# Proyecto Final BD2 — Grupo 6 · Transportes Akil S.A.C.

Base de datos de una empresa de transporte de encomiendas, dividida en **5 fases**.
Cada fase tiene su carpeta en `01_Proyecto_SQL/` con tres scripts y su respaldo:

| Archivo | Para qué sirve |
|---|---|
| `1_Script_FaseN.sql` | Construye la fase y al final crea su `.bak` en `C:\AkilFlow\` |
| `2_Consultas_FaseN.sql` | Consultas para mostrar la fase en la exposición |
| `3_Restaurar_FaseN.sql` | Restaura el `.bak` y deja la base tal como estaba al terminar esa fase |
| `AkilFlow_FaseN.bak` | Respaldo de la fase (desde la Fase 4 también `AkilFlow_DW_FaseN.bak`) |

| Fase | Carpeta | Tema (criterio de la rúbrica) |
|---|---|---|
| 1 | `Fase1_Tablas_Indices` | 6 tablas en 3FN, PK/FK/CHECK, datos e índices clúster / no clúster |
| 2 | `Fase2_Seguridad_Cifrado` | Logins y usuarios (2 capas), 3 roles con GRANT/DENY/REVOKE, cifrado AES_256 |
| 3 | `Fase3_Auditoria_Backups` | SQL Server Audit, Extended Events (> 2 s), backups FULL/DIFF/LOG cifrados y restauración |
| 4 | `Fase4_DataWarehouse_ETL` | Data Warehouse `AkilFlow_DW` en estrella (staging, 4 dimensiones, hechos) y ETL con MERGE |
| 5 | `Fase5_Consultas_OLAP` | Vista para BI, rol analista y consultas ROLLUP, CUBE, RANK, LAG, slice y dice |

## Requisitos

- **SQL Server 2022 Developer** (gratis) + SSMS. Express no sirve: no permite backups cifrados.
- Entrar en SSMS como administrador (autenticación de Windows).
- Para entrar con los logins del proyecto, activar el modo **mixto**: clic derecho en el servidor →
  Propiedades → Seguridad → "Modo de autenticación de SQL Server y Windows" → reiniciar el servicio.

## 1. Generar los `.bak` (una sola vez)

Abrir en SSMS y ejecutar con **F5**, en este orden:

1. `Fase1_Tablas_Indices/1_Script_Fase1.sql`
2. `Fase2_Seguridad_Cifrado/1_Script_Fase2.sql`
3. `Fase3_Auditoria_Backups/1_Script_Fase3.sql`
4. `Fase4_DataWarehouse_ETL/1_Script_Fase4.sql`
5. `Fase5_Consultas_OLAP/1_Script_Fase5.sql`

Cada script crea su respaldo en `C:\AkilFlow\`. Copia cada `.bak` a la carpeta de su fase para entregarlo.

> Ejecuta los cinco seguidos, sin las consultas de por medio: las consultas de la Fase 4 agregan
> encomiendas nuevas y cambiarían lo que guarda el `.bak` siguiente.

## 2. Restaurar una fase (en el aula)

1. Copia el `.bak` de esa fase en `C:\AkilFlow\`. Para las Fases 4 y 5 son dos archivos.
2. Abre `3_Restaurar_FaseN.sql` y ejecútalo con **F5**.
3. Abre `2_Consultas_FaseN.sql` y ejecútalo por bloques (seleccionar y F5).

Puedes restaurar cualquier fase en cualquier orden: cada `.bak` guarda ese momento del proyecto.
El script de restauración también vuelve a crear lo que **no viaja dentro de un `.bak`** porque
vive en `master`: logins, auditoría del servidor, Extended Events y el certificado de backups.

Si aparece *"Operating system error 5 (Access is denied)"*, copia los `.bak` en la carpeta `Backup`
de SQL Server (por ejemplo `C:\Program Files\Microsoft SQL Server\MSSQL16.MSSQLSERVER\MSSQL\Backup\`)
y cambia la línea `@carpeta` al inicio del script de restauración.

## Credenciales (laboratorio)

| Login | Contraseña | Usuario → Rol | Puede |
|---|---|---|---|
| `login_operador` | `Akil#Operador2026` | `usr_operador` → `rol_operador` | Registrar viajes y encomiendas. No borra y no ve el DNI |
| `login_supervisor` | `Akil#Supervisor2026` | `usr_supervisor` → `rol_supervisor` | Leer todo y descifrar el DNI y el teléfono. No modifica |
| `login_auditor` | `Akil#Auditor2026` | `usr_auditor` → `rol_auditor` | Ver la operación. No ve encomiendas ni el DNI de los conductores |
| `login_analista` | `Akil#Analista2026` | `usr_analista` → `rol_analista` (en `AkilFlow_DW`) | Leer la vista de reportes. No ve el staging |

Otras contraseñas: clave maestra de la base `Akil#ClaveMaestra2026`, clave maestra de `master`
`Akil#MasterServidor2026`, certificado de backups `Akil#Certificado2026`.

## Otros archivos

- `02_Informe/`, `03_Guion_Exposicion_18min.md` y `05_Presentacion/` son de la versión anterior del
  proyecto. Hay que actualizarlos a esta versión (números de tablas, roles y nombres de scripts).
