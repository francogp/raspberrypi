# Directrices de Desarrollo y Arquitectura del Proyecto (`raspberrypi`)

Este archivo define las reglas, restricciones y estándares que cualquier agente o desarrollador debe respetar al mantener o actualizar este repositorio.

---

## 1. Inventario `knownUsers.txt` desde IPDiff3 (Sanitización Obligatoria)

- **Fuente de Verdad**: El archivo [`knownUsers.txt`](knownUsers.txt) se genera a partir de la tabla `ping_results_mcp` (`table_id = 1`) de IPDiff3 vía MCP, complementado con las IPs públicas de CEVT definidas en `Linux-Automated-Scripts/systemScripts/sBin/ispConfigs.sh`.
- **Sanitización Obligatoria a Texto Plano Limpio**: Los comentarios de IPDiff3 contienen etiquetas HTML (`<b>`, `</b>`, `<i>`, `</i>`) y pueden contener tabulaciones (`\t`) o saltos de línea. Al regenerar `knownUsers.txt`, **siempre**:
  1. Eliminar todas las etiquetas HTML (`<[^>]+>`).
  2. Reemplazar `\t`, `\r`, `\n` por un espacio simple y colapsar espacios múltiples.
  3. Escapar comillas dobles, `$`, `` ` `` y `\` para Bash.
  4. Nunca guardar HTML crudo ni tabs dentro de `knownUsers.txt`.

---

## 2. Modularización y Reutilización de `Linux-Automated-Scripts`

- **Prohibición de Duplicar Librerías**: No copiar `emailTheme.sh`, `include.sh`, `configureMsmtp.sh`, `configureSsh.sh` ni `updateOS.sh` dentro de este repositorio.
- **Uso de `/opt/systemScripts`**: [`include.sh`](include.sh) importa `/opt/systemScripts/uBin/myLogTools.sh` y `/opt/systemScripts/sBin/include.sh` (que a su vez carga `/opt/systemScripts/sBin/emailTheme.sh`). Los scripts de configuración base (`configureMail.sh`, `configureSsh.sh`, `updateOS.sh`) delegan directamente a `/opt/systemScripts/sBin/`.
- Para pruebas locales sin `/opt/systemScripts` instalado, `include.sh` admite la variable de entorno `LINUX_AUTOMATED_SCRIPTS_DIR`.

---

## 3. Sistema Unificado de Plantillas y Correo (`emailTheme.sh`)

- **Prohibición de HTML/Tablas Ad-hoc**: Ningún script que envíe correos debe construir etiquetas `<table>`, `<tr>`, `<td>` o `<style>` manuales.
- **Uso Obligatorio de Helpers**: Todo correo de OpenCanary debe construirse con las funciones de `/opt/systemScripts/sBin/emailTheme.sh` (`renderEmailCard`, `renderNoticeBox`, `renderSectionTitle`, `renderKeyValueTable`, `renderTableStart`, `renderTableRow`, `renderTableEnd`, `renderBadge`, `sendHtmlEmail`).
- **Parseo Seguro de JSON**: Nunca modificar JSON con `sed` ni imprimir JSON con `echo -e`. Parsear siempre con `jq` usando `printf '%s'`.

---

## 4. Seguridad del Honeypot (UFW Deshabilitado)

- **Nunca activar UFW en `honeypot.cevt.ar`**: A diferencia de otros servidores, el honeypot expone puertos trampa (21, 22, 23, 80, 1433, 3306, 3389, 5000, 6379, 8080, etc.) para OpenCanary. Tanto `configureMsmtp.sh` como `updateOS.sh` en `Linux-Automated-Scripts` omiten explícitamente `configureUfw.sh` cuando `HOST_NAME == "honeypot.cevt.ar"`.

---

## 5. Prohibición de Despliegues Autónomos a Producción

- Ningún agente debe ejecutar `uploadScriptsToServers.sh` ni comandos SSH/rsync contra la Raspberry Pi en producción de forma autónoma. Los cambios se validan localmente y se entregan las instrucciones para que el usuario despliegue cuando lo decida.
