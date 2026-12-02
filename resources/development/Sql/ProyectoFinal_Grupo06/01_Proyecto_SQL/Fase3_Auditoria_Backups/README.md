# Fase 3 — Auditoría, Extended Events y plan de respaldos (DRP)

**Archivo:** `Consultas_Fase3.sql` · **Base:** `AkilFlowOperaciones` · **Criterio 4** de la rúbrica

Antes: haber ejecutado `Restaurar_Proyecto.sql`, que enciende la auditoría y Extended Events.
Ejecuta cada bloque hasta su `GO`. Algunos esperan 2 o 3 segundos a propósito.
Los archivos se guardan en `C:\AkilFlow\Auditoria`, `C:\AkilFlow\XEvents` y `C:\AkilFlow\Backups`.

## Bloques

### 1. Auditoría (SQL Server Audit)

| # | Qué hace | Qué vas a ver |
|---|---|---|
| 1.1 | Comprueba que la auditoría está encendida | `Audit_AkilFlow` y `Audit_Base_AkilFlow` con `encendida = 1` |
| 1.2 | El operador lee encomiendas e intenta borrar una | Unas filas y el mensaje `Error esperado: The DELETE permission was denied...` |
| 1.3 | Lee la bitácora (`fn_get_audit_file`) | Las últimas 10 acciones: fecha, `accion` (`SL` = SELECT, `DL` = DELETE, `UP` = UPDATE), `permitido` (1 = sí, **0 = denegado**), usuario, objeto y la sentencia exacta. Queda registrado incluso el DELETE que **falló** |

### 2. Extended Events (consultas de más de 2 segundos)

| # | Qué hace | Qué vas a ver |
|---|---|---|
| 2.1 | Ejecuta una consulta que tarda 3 s (`WAITFOR`) | El conteo de encomiendas, después de 3 segundos |
| 2.2 | Ejecuta una consulta rápida | El conteo de viajes. Esta **no** se registra |
| 2.3 | Lee el archivo `.xel` | La consulta lenta con `segundos ≈ 3.0`, el usuario y su texto. La rápida no aparece |

### 3. Respaldos FULL → DIFF → LOG (cifrados con AES_256)

| # | Qué hace | Qué vas a ver |
|---|---|---|
| 3.0 | Muestra el modelo de recuperación | `FULL`, necesario para respaldar el LOG |
| 3.1–3.3 | Backup FULL; agrega el vehículo `DRP-001`; backup DIFF; agrega `DRP-002`; backup LOG | En *Mensajes*: `BACKUP DATABASE successfully processed...` tres veces |
| 3.4 | Historial de backups (`msdb`) | 3 filas: `FULL`, `DIFF` y `LOG`, todas con `cifrado = aes_256` |

En la PC del aula también aparece el aviso *"The certificate used for encrypting ... has not been
backed up"*. Es normal: el certificado se creó nuevo al restaurar. No impide nada.

### 4. Simulacro de desastre

| # | Qué hace | Qué vas a ver |
|---|---|---|
| 4 | Restaura la cadena en otra base, `AkilFlowOperaciones_DR`: FULL y DIFF con `NORECOVERY`, LOG con `RECOVERY` | `RESTORE ... successfully processed` tres veces |
| 4.1 | Comprueba que no se perdió nada | `DRP-001` (vino en el DIFF) y `DRP-002` (vino en el LOG); `encomiendas_original = encomiendas_restaurada`; `CHECKDB sin errores` |
| 4.2 | Limpieza | Borra los vehículos de prueba y la base `_DR` |

- **NORECOVERY:** "espera, todavía faltan backups".
- **RECOVERY:** "este es el último, deja la base lista".
- **Regla 3-2-1:** 3 copias, en 2 medios distintos, 1 fuera de la empresa.
- **Objetivos:** RPO de 15 min (backup de LOG) y RTO de 1 hora.
