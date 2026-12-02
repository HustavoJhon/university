# Fase 2 — Seguridad (logins, usuarios, roles) y cifrado AES_256

**Archivo:** `Consultas_Fase2.sql` · **Base:** `AkilFlowOperaciones` · **Criterio 3** de la rúbrica

Antes: haber ejecutado `Restaurar_Proyecto.sql`. Ejecuta cada bloque seleccionándolo y con F5.
Los mensajes de error aparecen en la pestaña **Mensajes**.

## Idea

- **Capa 1, LOGIN:** permite entrar al servidor (vive en `master`).
- **Capa 2, USER:** permite entrar a la base. Cada usuario pertenece a un **rol** con sus permisos.
- **Cifrado:** clave maestra → certificado `cert_akilflow` → llave `llave_akilflow` (AES_256).
  El DNI del remitente y el teléfono del destinatario se guardan como `VARBINARY`; el texto plano se borró.

| Rol | Puede | No puede |
|---|---|---|
| `rol_operador` | Ver catálogos; leer, insertar y actualizar viajes y encomiendas | Borrar nada; descifrar el DNI |
| `rol_supervisor` | Leer todo y **descifrar** DNI y teléfono | Insertar, actualizar o borrar |
| `rol_auditor` | Ver sucursales, rutas, vehículos, viajes y conductores | Ver la columna `dni` de conductores; ver encomiendas |

## Bloques

| # | Qué hace | Qué vas a ver |
|---|---|---|
| 1 | Une usuario → login → rol | 3 filas: `usr_operador / login_operador / rol_operador`, y lo mismo para supervisor y auditor |
| 2 | Matriz de permisos | 24 filas con `GRANT` o `DENY`, el permiso y el objeto. Ejemplo: `rol_auditor DENY SELECT conductores dni` (permiso a nivel de columna) |
| 3 | Pruebas como **operador** (`EXECUTE AS USER`) | Ve los viajes. En encomiendas, `dni_cifrado` sale como bytes `0x00...`. Al intentar borrar: `Operador: The DELETE permission was denied...` |
| 4 | Pruebas como **supervisor** | Abre la llave y ve el DNI y el teléfono **descifrados** (ej. `ENC000001 · Pedro Ruiz · 40000001 · 900000013`). Al intentar modificar: `Supervisor: The UPDATE permission was denied...` |
| 5 | Pruebas como **auditor** | Ve los conductores sin DNI. Si pide el `dni`: `The SELECT permission was denied on the column 'dni'...`. Si pide encomiendas: permiso denegado |
| 6 | **REVOKE** vs **DENY** | Tras quitarle el permiso sobre vehículos: `Después del REVOKE: The SELECT permission was denied...`. Luego se lo devuelve con `GRANT` |
| 7 | Leer el DNI **sin abrir la llave** | La columna `dni_sin_llave` sale `NULL`: sin la llave nadie ve el dato |

`REVOKE` solo quita el permiso dado: queda "sin permiso", pero otro rol podría dárselo. `DENY` lo
prohíbe aunque otro rol lo conceda.

## Probar entrando con cada login (opcional)

Con la instancia en modo mixto, en SSMS: **Conectar** → *Autenticación de SQL Server*.

| Login | Contraseña |
|---|---|
| `login_operador` | `Akil#Operador2026` |
| `login_supervisor` | `Akil#Supervisor2026` |
| `login_auditor` | `Akil#Auditor2026` |
