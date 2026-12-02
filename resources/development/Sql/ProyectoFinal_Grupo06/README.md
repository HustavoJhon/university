# Proyecto Final BD2 — Grupo 6 · Transportes Akil S.A.C.

Base de datos de una empresa de transporte de encomiendas, construida en **5 fases** y entregada
en **dos respaldos**, igual que antes:

- `AkilFlowOperaciones.bak`: base de operaciones (OLTP), Fases 1 a 3.
- `dwh_AkilFlow.bak`: Data Warehouse, Fases 4 y 5.

```
01_Proyecto_SQL/
├── AkilFlowOperaciones.bak      ← respaldo de operaciones
├── dwh_AkilFlow.bak             ← respaldo del Data Warehouse
├── Restaurar_Proyecto.sql       ← 1) restaurar (F5)
├── Fase1_Tablas_Indices/Consultas_Fase1.sql      ← 2) probar cada fase
├── Fase2_Seguridad_Cifrado/Consultas_Fase2.sql
├── Fase3_Auditoria_Backups/Consultas_Fase3.sql
├── Fase4_DataWarehouse_ETL/Consultas_Fase4.sql
├── Fase5_Consultas_OLAP/Consultas_Fase5.sql
└── codigo_fuente/               ← cómo se construyeron las bases (no hace falta ejecutarlo)
```

| Fase | Qué se prueba (criterio de la rúbrica) |
|---|---|
| 1 | 6 tablas en 3FN, PK/FK/CHECK y el índice no clúster en el plan de ejecución (de Scan a Seek, 2 lecturas) |
| 2 | Logins y usuarios (2 capas), 3 roles con GRANT/DENY/REVOKE y cifrado AES_256 del DNI y teléfono |
| 3 | Bitácora de auditoría, Extended Events (> 2 s), backups FULL/DIFF/LOG cifrados y simulacro de restauración |
| 4 | Data Warehouse en estrella (staging, 4 dimensiones, hechos), conciliación y ETL incremental con MERGE |
| 5 | Vista para BI, rol analista y consultas ROLLUP, CUBE, RANK, LAG, ROW_NUMBER, slice y dice |

## Requisitos

- **SQL Server 2022 Developer** (gratis) + SSMS. Express no sirve: no permite backups cifrados (Fase 3).
- Entrar en SSMS como administrador (autenticación de Windows).
- Para entrar con los logins del proyecto, activar el modo **mixto**: clic derecho en el servidor →
  Propiedades → Seguridad → "Modo de autenticación de SQL Server y Windows" → reiniciar el servicio.

## Cómo probar

1. Copia `AkilFlowOperaciones.bak` y `dwh_AkilFlow.bak` en `C:\AkilFlow\`.
2. Abre `Restaurar_Proyecto.sql` y ejecútalo con **F5**. Restaura las dos bases y vuelve a crear
   lo que **no viaja dentro de un `.bak`** porque vive en `master`: logins, auditoría del servidor,
   Extended Events y el certificado de backups.
3. Abre `Consultas_Fase1.sql` … `Consultas_Fase5.sql` y ejecútalos por bloques (seleccionar y F5).
   En la Fase 1 activa antes "Incluir plan de ejecución real" (Ctrl+M).

Si aparece *"Operating system error 5 (Access is denied)"*, copia los `.bak` en la carpeta `Backup`
de SQL Server (por ejemplo `C:\Program Files\Microsoft SQL Server\MSSQL16.MSSQLSERVER\MSSQL\Backup\`)
y cambia la línea `@carpeta` al inicio de `Restaurar_Proyecto.sql`.

En la Fase 3, el aviso *"The certificate used for encrypting ... has not been backed up"* es normal
en la PC del aula: el certificado de backups se crea nuevo al restaurar.

## Volver a generar los `.bak`

- **Docker (Linux):** `01_Proyecto_SQL/codigo_fuente/generar_baks_docker.sh generar` y luego `probar`.
- **Windows:** ejecutar con F5 `codigo_fuente/1_Script_Fase1.sql` … `1_Script_Fase5.sql` y luego
  `codigo_fuente/Generar_Backups.sql` (deja los `.bak` en `C:\AkilFlow\`).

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
