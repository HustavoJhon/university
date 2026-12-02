#!/usr/bin/env bash
# Genera los 2 .bak en Docker (SQL Server 2022) y los prueba en un contenedor limpio.
# Uso: ./generar_baks_docker.sh generar | probar | limpiar
set -euo pipefail
PROY="$(cd "$(dirname "$0")/.." && pwd)"
SA='Akil#Sa.Prueba2026'
SQLCMD=/opt/mssql-tools18/bin/sqlcmd
RAIZ=/var/opt/mssql/akil
IMG=mcr.microsoft.com/mssql/server:2022-latest
TMPD="$(mktemp -d)"

levantar() {  # levantar <nombre> <puerto>
  docker rm -f "$1" >/dev/null 2>&1 || true
  docker run -d --name "$1" -e ACCEPT_EULA=Y -e "MSSQL_SA_PASSWORD=$SA" -e MSSQL_PID=Developer \
    -p "$2:1433" "$IMG" >/dev/null
  until docker exec "$1" "$SQLCMD" -C -S localhost -U sa -P "$SA" -Q 'SELECT 1' >/dev/null 2>&1; do sleep 2; done
  docker exec -u 0 "$1" bash -c "mkdir -p $RAIZ && chown -R mssql $RAIZ"
  echo "== $1 listo"
}

correr() {  # correr <contenedor> <archivo.sql>
  echo; echo "########## $2"
  perl -pe 's{C:\\AkilFlow\\?([^'"'"']*)}{ my $r = $1; $r =~ s/\\/\//g; "'"$RAIZ"'/$r" }ge' \
       "$PROY/$2" > "$TMPD/actual.sql"
  docker cp "$TMPD/actual.sql" "$1:/tmp/actual.sql" >/dev/null
  docker exec "$1" "$SQLCMD" -C -I -b -f 65001 -S localhost -U sa -P "$SA" -W -s '|' -i /tmp/actual.sql
}

FASES=(codigo_fuente/1_Script_Fase1.sql codigo_fuente/1_Script_Fase2.sql
       codigo_fuente/1_Script_Fase3.sql codigo_fuente/1_Script_Fase4.sql
       codigo_fuente/1_Script_Fase5.sql)
CONSULTAS=(Fase1_Tablas_Indices/Consultas_Fase1.sql Fase2_Seguridad_Cifrado/Consultas_Fase2.sql
       Fase3_Auditoria_Backups/Consultas_Fase3.sql Fase4_DataWarehouse_ETL/Consultas_Fase4.sql
       Fase5_Consultas_OLAP/Consultas_Fase5.sql)

case "${1:-}" in
  generar)
    levantar akil-gen 14335
    for f in "${FASES[@]}"; do correr akil-gen "$f"; done
    correr akil-gen codigo_fuente/Generar_Backups.sql
    docker cp akil-gen:$RAIZ/AkilFlowOperaciones.bak "$PROY/"
    docker cp akil-gen:$RAIZ/dwh_AkilFlow.bak "$PROY/"
    ls -la "$PROY"/*.bak ;;
  probar)
    levantar akil-aula 14336
    docker cp "$PROY/AkilFlowOperaciones.bak" akil-aula:$RAIZ/
    docker cp "$PROY/dwh_AkilFlow.bak" akil-aula:$RAIZ/
    docker exec -u 0 akil-aula chown -R mssql $RAIZ
    correr akil-aula Restaurar_Proyecto.sql
    for f in "${CONSULTAS[@]}"; do correr akil-aula "$f"; done
    echo; echo "== TODO OK" ;;
  limpiar)
    docker rm -f akil-gen akil-aula ;;
esac
