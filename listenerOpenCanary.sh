#!/usr/bin/env bash
#
# Copyright (c) 2023. Cooperativa Eléctrica de Venado Tuerto. Autor: Pellegrini Franco Gastón
#

#sudo journalctl -u opencanarylistener -b

#sudo git -C raspberrypi pull && sudo bash raspberrypi/updateOpenCanary.sh

#ps aux | grep 1514
#kill -9 70894

#test
#echo '{"dst_host": "9.9.9.9", "dst_port": 21, "local_time": "2015-07-20 13:38:21.281259", "logdata": {"PASSWORD": "default", "USERNAME": "admin"}, "logtype": 1000, "node_id": "AlertTest","src_host": "8.8.8.8", "src_port": 49635}' | nc -v -q 1 127.0.0.1 1514

#sudo netstat -ltup | grep 1514
#jq '.' <<<  '[{"dst_host": "9.9.9.9", "dst_port": 21, "local_time": "2015-07-20 13:38:21.281259", "logdata": {"PASSWORD": "default", "USERNAME": "admin"}, "logtype": 2000, "node_id": "AlertTest","src_host": "8.8.8.8", "src_port": 49635},{"dst_host": "8.9.9.8", "dst_port": 217, "local_time": "2015-07-20 13:39:27.59", "logdata": {"PASSWORD": "default4", "USERNAME": "admin2"}, "logtype": 2001, "node_id": "AlertTest","src_host": "8.4.8.4", "src_port": 496335}]'

#sudo bash raspberrypi/listenerOpenCanary.sh

# ======== START configs ========
MSG_UNTIL_SEND_MAIL=1000
LOW_DANGER_MSG_GE_THAN=2000
OPEN_CANARY_LISTEN_PORT=1514
OPEN_CANARY_MAILER_PORT=1515
# ======== END configs ========

listenerOpenCanaryScriptName="listenerOpenCanary.sh"

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)

if [ -z ${includeScriptName+x} ]; then
  source "${SCRIPT_DIR}/include.sh"
fi

#if [[ $(/usr/bin/id -u) -ne 0 ]]; then
#  echo "not running as root"
#  exit 1
#fi

if [ -z ${configScriptName+x} ]; then
  source "${SCRIPT_DIR}/configs.sh"
fi

if [ -f "${SCRIPT_DIR}/knownUsers.txt" ]; then
  # shellcheck source=/dev/null
  source "${SCRIPT_DIR}/knownUsers.txt"
else
  declare -A KnownUsers=()
fi

if [ -z ${reportOpenCanaryLowDangerTo+x} ]; then
  echo "var reportOpenCanaryLowDangerTo is unset"
  exit 100
else
  echo "reportOpenCanaryLowDangerTo is set to '${reportOpenCanaryLowDangerTo}'"
fi

if [ -z ${reportOpenCanaryDangerTo+x} ]; then
  echo "var reportOpenCanaryDangerTo is unset"
  exit 100
else
  echo "reportOpenCanaryDangerTo is set to '${reportOpenCanaryDangerTo}'"
fi

declare -A LogTypes
LogTypes=(
  ["1000"]="BASE BOOT"
  ["1001"]="BASE MSG"
  ["1002"]="BASE DEBUG"
  ["1003"]="BASE ERROR"
  ["1004"]="BASE PING"
  ["1005"]="BASE CONFIG SAVE"
  ["1006"]="BASE EXAMPLE"
  ["2000"]="FTP LOGIN ATTEMPT"
  ["3000"]="HTTP GET"
  ["3001"]="HTTP POST LOGIN ATTEMPT"
  ["4000"]="SSH NEW CONNECTION"
  ["4001"]="SSH REMOTE VERSION SENT"
  ["4002"]="SSH LOGIN ATTEMPT"
  ["5000"]="SMB FILE OPEN"
  ["5001"]="PORT SYN"
  ["5002"]="PORT NMAP OS"
  ["5003"]="PORT NMAP NULL"
  ["5004"]="PORT NMAP XMAS"
  ["5005"]="PORT NMAP FIN"
  ["6001"]="TELNET LOGIN ATTEMPT"
  ["7001"]="HTTP PROXY LOGIN ATTEMPT"
  ["8001"]="MYSQL LOGIN ATTEMPT"
  ["9001"]="MSSQL LOGIN SQL AUTH"
  ["9002"]="MSSQL LOGIN WIN AUTH"
  ["10001"]="TFTP"
  ["11001"]="NTP MONLIST"
  ["12001"]="VNC"
  ["13001"]="SNMP CMD"
  ["14001"]="RDP"
  ["15001"]="SIP REQUEST"
  ["16001"]="GIT CLONE REQUEST"
  ["17001"]="REDIS COMMAND"
  ["18001"]="TCP BANNER CONNECTION MADE"
  ["18002"]="TCP BANNER KEEP ALIVE CONNECTION MADE"
  ["18003"]="TCP BANNER KEEP ALIVE SECRET RECEIVED"
  ["18004"]="TCP BANNER KEEP ALIVE DATA RECEIVED"
  ["18005"]="TCP BANNER DATA RECEIVED"
  ["99000"]="USER 0"
  ["99001"]="USER 1"
  ["99002"]="USER 2"
  ["99003"]="USER 3"
  ["99004"]="USER 4"
  ["99005"]="USER 5"
  ["99006"]="USER 6"
  ["99007"]="USER 7"
  ["99008"]="USER 8"
  ["99009"]="USER 9"
)

PortGRE="(protocolo IP 47) Enrutamiento y acceso remoto"
PortESP="IPSec ESP (protocolo IP 50) Enrutamiento y acceso remoto"
PortAH="IPSec AH (protocolo IP 51) Enrutamiento y acceso remoto"
PortTCP=(
  ["1"]="Multiplexor TCP"
  ["5"]="Entrada de trabajo remota"
  ["7"]="Protocolo Echo (Eco) Responde con eco a llamadas remotas"
  ["9"]="Protocolo Discard, elimina cualquier dato que recibe, sirve para la evaluación de conexiones"
  ["11"]="Servicio del sistema para listar los puertos conectados"
  ["13"]="Protocolo Daytime, envía la fecha y hora actuales"
  ["17"]="Quote of the Day, envía la cita del día"
  ["18"]="Protocolo de envío de mensajes"
  ["19"]="Protocolo Chargen o Generador de caracteres, envía flujos infinitos de caracteres"
  ["20"]="FTPS File Transfer Protocol (Protocolo de Transferencia de Ficheros) - datos"
  ["21"]="FTP File Transfer Protocol (Protocolo de Transferencia de Ficheros) - control"
  ["22"]="SSH, scp, SFTP"
  ["23"]="Telnet manejo remoto de equipo, inseguro"
  ["25"]="SMTP Simple Mail Transfer Protocol (Protocolo Simple de Transferencia de Correo)"
  ["37"]="Time Protocol. Sincroniza hora y fecha"
  ["39"]="Protocolo de ubicación de recursos"
  ["42"]="Servicio de nombres de Internet"
  ["43"]="Servicio de directorio WHOIS"
  ["49"]="Terminal Access Controller Access Control System para el acceso y autenticación basado en TCP/IP"
  ["50"]="Protocolo de verificación de correo remoto"
  ["53"]="DNS Domain Name System (Sistema de Nombres de Dominio), por ejemplo BIND"
  ["63"]="Servicios extendidos de WHOIS (WHOIS++)"
  ["66"]="Software de red que permite acceso remoto entre los programas y la base de datos Oracle."
  ["70"]="Gopher"
  ["79"]="Finger"
  ["80"]="HTTP HyperText Transfer Protocol (Protocolo de Transferencia de HiperTexto) (WWW)"
  ["88"]="Kerberos Agente de autenticación"
  ["95"]="Extensión del protocolo Telnet"
  ["101"]="Servicios de nombres de host en máquinas SRI-NIC"
  ["107"]="Telnet remoto"
  ["109"]="POP2 Post Office Protocol (E-mail)"
  ["110"]="POP3 Post Office Protocol (E-mail)"
  ["111"]="sunrpc"
  ["113"]="ident (auth) antiguo sistema de identificación"
  ["115"]="SFTP (Simple FTP) Protocolo de transferencia de archivos simple"
  ["117"]="Servicios de rutas de Unix-to-Unix Copy Protocol (UUCP)"
  ["119"]="NNTP usado en los grupos de noticias de usenet"
  ["135"]="epmap"
  ["143"]="IMAP4 Internet Message Access Protocol (E-mail)"
  ["139"]="NetBIOS Servicio de sesiones"
  ["174"]="Cola de transporte de correos electrónicon MAILQ"
  ["177"]="XDMCP Protocolo de gestión de displays en X11"
  ["178"]="Servidor de ventanas NeXTStep"
  ["179"]="Border Gateway Protocol"
  ["194"]="Internet Relay Chat"
  ["199"]="SNMP UNIX Multiplexer"
  ["201"]="Enrutamiento AppleTalk"
  ["202"]="Enlace de nembres AppleTalk"
  ["204"]="Echo AppleTalk"
  ["206"]="Zona de información AppleTalk"
  ["209"]="Protocolo de transferencia rápida de correo (QMTP)"
  ["210"]="Base de datos NISO Z39.50"
  ["213"]="El protocolo de intercambio de paquetes entre redes (IPX)"
  ["220"]="IMAP versión 3"
  ["245"]="Servicio LINK / 3-DNS iQuery"
  ["347"]="Servicio de administración de cintas y archivos FATMEN"
  ["363"]="Túnel RSVP"
  ["369"]="Portmapper del sistema de archivos Coda"
  ["370"]="Servicios de autenticación del sistema de archivos Coda"
  ["372"]="UNIX LISTSERV"
  ["389"]="LDAP Protocolo de acceso ligero a Directorios"
  ["427"]="Protocolo de ubicación de servicios (SLP)"
  ["434"]="Agente móvil del Protocolo Internet"
  ["435"]="Gestor móvil del Protocolo Internet"
  ["443"]="HTTPS/SSL usado para la transferencia segura de páginas web"
  ["444"]="Protocolo simple de Network Pagging"
  ["445"]="Microsoft-DS (Active Directory, compartición en Windows, gusano Sasser, Agobot) o también es usado por Microsoft-DS compartición de ficheros"
  ["465"]="SMTP Sobre SSL. Utilizado para el envío de correo electrónico (E-mail)"
  ["512"]="exec"
  ["513"]="Rlogin"
  ["515"]="usado para la impresión en windows"
  ["587"]="SMTP Sobre TLS"
  ["591"]="FileMaker 6.0 (alternativa para HTTP, ver puerto 80)"
  ["631"]="CUPS sistema de impresión de Unix"
  ["666"]="identificación de Doom para jugar sobre TCP"
  ["690"]="VATP (Velneo Application Transfer Protocol) Protocolo de comunicaciones de Velneo"
  ["993"]="IMAP4 sobre SSL (E-mail)"
  ["995"]="POP3 sobre SSL (E-mail)"
  ["1001"]="SOCKS Proxy"
  ["1337"]="suele usarse en máquinas comprometidas o infectadas"
  ["1352"]="IBM Lotus Notes/Domino RCP"
  ["1433"]="Microsoft-SQL-Server"
  ["1434"]="Microsoft-SQL-Monitor"
  ["1494"]="Citrix MetaFrame Cliente IC"
  ["1512"]="WINS Windows Internet Naming Service"
  ["1521"]="Oracle puerto de escucha por defecto"
  ["1723"]="Enrutamiento y Acceso Remoto para VPN con PPTP."
  ["1761"]="Novell Zenworks Remote Control utility"
  ["1812"]="RADIUS authentication protocol, radius"
  ["1813"]="RADIUS accounting protocol, radius-acct"
  ["1883"]="MQTT protocol"
  ["1863"]="MSN Messenger"
  ["1935"]="FMS Flash Media Server"
  ["2049"]="NFS Archivos del sistema de red"
  ["2082"]="cPanel puerto por defecto"
  ["2083"]="CPanel puerto por defecto sobre SSL"
  ["2086"]="Web Host Manager puerto por defecto"
  ["3030"]="NetPanzer"
  ["3074"]="Xbox Live"
  ["3128"]="HTTP usado por web caches y por defecto en Squid cache | NDL-AAS"
  ["3306"]="MySQL sistema de gestión de bases de datos"
  ["3389"]="RDP (Remote Desktop Protocol) Terminal Server"
  ["3396"]="Novell agente de impresión NDPS"
  ["3690"]="Subversion (sistema de control de versiones)"
  ["4200"]="Angular, puerto por defecto"
  ["4443"]="AOL Instant Messenger (sistema de mensajería)"
  ["4662"]="eMule (aplicación de compartición de ficheros)"
  ["4899"]="RAdmin (Remote Administrator), herramienta de administración remota (normalmente troyanos)"
  ["5000"]="Universal plug-and-play"
  ["5001"]="Agente v6 Datadog"
  ["5190"]="AOL y AOL Instant Messenger"
  ["5222"]="Jabber/XMPP conexión de cliente"
  ["5223"]="Jabber/XMPP puerto por defecto para conexiones de cliente SSL"
  ["5269"]="Jabber/XMPP conexión de servidor"
  ["5432"]="PostgreSQL sistema de gestión de bases de datos"
  ["5517"]="Setiqueue proyecto SETI@Home"
  ["5631"]="PC-Anywhere protocolo de escritorio remoto"
  ["5400"]="VNC protocolo de escritorio remoto (usado sobre HTTP)"
  ["5500"]="VNC protocolo de escritorio remoto (usado sobre HTTP)"
  ["5600"]="VNC protocolo de escritorio remoto (usado sobre HTTP)"
  ["5700"]="VNC protocolo de escritorio remoto (usado sobre HTTP)"
  ["5800"]="VNC protocolo de escritorio remoto (usado sobre HTTP)"
  ["5900"]="VNC protocolo de escritorio remoto (conexión normal)"
  ["6000"]="X11 usado para X-windows"
  ["6129"]="Dameware Software conexión remota"
  ["6346"]="Gnutella compartición de ficheros (Limewire, etc.)"
  ["6667"]="IRC IRCU Internet Relay Chat"
  ["6881"]="BitTorrent puerto por defecto"
  ["6969"]="BitTorrent puerto de tracker"
  ["7100"]="Servidor de Fuentes X11"
  ["8000"]="iRDMI por lo general, usado erróneamente en sustitución de 8080. También utilizado en el servidor de streaming ShoutCast."
  ["8080"]="HTTP HTTP-ALT ver puerto 80. Tomcat lo usa como puerto por defecto."
  ["8118"]="privoxy"
  ["9009"]="Pichat peer-to-peer chat server"
  ["9898"]="Gusano Dabber (troyano/virus)"
  ["10000"]="Webmin (Administración remota web)"
  ["19226"]="Panda Security Puerto de comunicaciones de Panda Agent."
  ["12345"]="NetBus en:NetBus (troyano/virus)"
  ["25565"]="Minecraft Puerto por defecto usado por servidores del juego."
  ["31337"]="Back Orifice herramienta de administración remota (por lo general troyanos)"
  ["41121"]="Protocolo de transferencia utilizado por Pandora FMS."
  ["42000"]="Utilizado por Percona Monitoring Management para recoger métricas generales."
  ["42001"]="Utilizado por Percona Monitoring Management para recabar datos de desempeño."
  ["42002"]="Utilizado por Percona Monitoring Management para recabar métricas de MySQL."
  ["27017"]="Utilizado por Percona Monitoring Management para recabar métricas de MongoDB."
  ["42004"]="Utilizado por Percona Monitoring Management para recabar métricas de ProxySQL."
  ["45003"]="Calivent herramienta de administración remota SSH con análisis de paquetes."
  ["60666"]="SSH personalizado."
  ["636"]="LDAPS - LDAP sobre SSL/TLS"
  ["873"]="rsync - Sincronización de archivos"
  ["1194"]="OpenVPN"
  ["2375"]="Docker Daemon API sin TLS"
  ["2376"]="Docker Daemon API con TLS"
  ["3000"]="Servicio Web / Grafana / Node.js"
  ["4444"]="Metasploit / Puerto común de troyanos"
  ["5060"]="SIP - Telefonía VoIP"
  ["5061"]="SIP-TLS - Telefonía VoIP cifrada"
  ["5555"]="Android Debug Bridge (ADB)"
  ["5672"]="AMQP / RabbitMQ"
  ["5901"]="VNC - Display :1"
  ["5985"]="WinRM - Administración remota Windows HTTP"
  ["5986"]="WinRM - Administración remota Windows HTTPS"
  ["6379"]="Redis - Base de datos en memoria"
  ["6443"]="Kubernetes API Server"
  ["8081"]="HTTP Alternativo / Paneles Web"
  ["8291"]="MikroTik WinBox"
  ["8443"]="HTTPS Alternativo"
  ["8728"]="MikroTik RouterOS API"
  ["8729"]="MikroTik RouterOS API-SSL"
  ["8883"]="MQTT sobre TLS"
  ["8888"]="HTTP Alternativo / Jupyter / Paneles"
  ["9000"]="PHP-FPM / Portainer / SonarQube"
  ["9090"]="Prometheus / Cockpit / Web Admin"
  ["9100"]="Impresoras JetDirect / Prometheus Node Exporter"
  ["9200"]="Elasticsearch HTTP API"
  ["9418"]="Git Daemon"
  ["11211"]="Memcached"
)

PortUDP=(
  ["53"]="DNS Domain Name System (Sistema de Nombres de Dominio), por ejemplo BIND | FaceTime"
  ["66"]="Software de red que permite acceso remoto entre los programas y la base de datos Oracle."
  ["67"]="BOOTP BootStrap Protocol (servidor), también usado por DHCP"
  ["68"]="BOOTP BootStrap Protocol (cliente), también usado por DHCP"
  ["69"]="TFTP Trivial File Transfer Protocol (Protocolo Trivial de Transferencia de Ficheros)"
  ["123"]="NTP Protocolo de sincronización de tiempo"
  ["137"]="NetBIOS Servicio de nombres"
  ["138"]="NetBIOS Servicio de envío de datagramas"
  ["161"]="SNMP Simple Network Management Protocol"
  ["162"]="SNMP-trap"
  ["500"]="IPSec ISAKMP, Autoridad de Seguridad Local"
  ["514"]="syslog usado para logs del sistema"
  ["520"]="RIP Routing Information Protocol (Protocolo de Información de Enrutamiento)"
  ["521"]="RIP Routing Information Protocol IPv6 (Protocolo de Información de Enrutamiento Internet v6)"
  ["1194"]="OpenVPN Puerto por defecto en NAS Synology y QNAP"
  ["1701"]="Enrutamiento y Acceso Remoto para VPN con L2TP."
  ["1720"]="H.323"
  ["1812"]="RADIUS authentication protocol, radius"
  ["1813"]="RADIUS accounting protocol, radius-acct"
  ["2427"]="Cisco MGCP"
  ["3074"]="Xbox Live"
  ["3799"]="RADIUS CoA -change of authorization"
  ["3030"]="NetPanzer"
  ["4443"]="AOL Instant Messenger (sistema de mensajería)"
  ["4672"]="eMule (aplicación de compartición de ficheros)"
  ["5060"]="Session Initiation Protocol (SIP)"
  ["5632"]="PC-Anywhere protocolo de escritorio remoto"
  ["6112"]="Blizzard"
  ["6347"]="Gnutella"
  ["6348"]="Gnutella"
  ["6349"]="Gnutella"
  ["6350"]="Gnutella"
  ["6355"]="Gnutella"
  ["7100"]="Servidor de Fuentes X11"
  ["1434"]="Microsoft SQL Server Browser"
  ["1900"]="SSDP / UPnP - Descubrimiento de dispositivos"
  ["4500"]="IPsec NAT-T"
  ["5353"]="mDNS / Bonjour - Descubrimiento en LAN"
  ["5678"]="MikroTik MNDP - Neighbor Discovery"
  ["11211"]="Memcached"
  ["20561"]="MikroTik MAC-WinBox"
  ["51820"]="WireGuard VPN"
)

cleanup() {
  if [ "${HONEYPOT_LIB_ONLY:-false}" != "true" ]; then
    # kill all processes whose parent is this process
    pkill -P $$
  fi
}

for sig in INT QUIT HUP TERM; do
  trap "
    cleanup
    trap - $sig EXIT
    kill -s $sig "'"$$"' "$sig"
done
trap cleanup EXIT

function periodicCommit() {
  while true; do
    #    echo "periodic commit => sleeping"
    sleep 60s
    #    echo "periodic commit => sending"
    printf 'COMMIT!;\n' | nc -N -q 0 127.0.0.1 ${OPEN_CANARY_MAILER_PORT}
    #    echo "periodic commit => submitted"
  done
}

function escapeHtml() {
  printf '%s' "${1:-}" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g; s/'"'"'/\&#39;/g'
}

function inferProtocol() {
  local proto="${1:-}"
  local logtype="${2:-}"
  local port="${3:-}"

  if [ -n "${proto}" ] && [ "${proto}" != "-" ] && [ "${proto}" != "null" ]; then
    printf '%s' "${proto^^}"
    return
  fi

  if [[ "${logtype}" =~ ^[0-9]+$ ]]; then
    case "${logtype}" in
      10001|11001|13001|15001)
        printf '%s' "UDP"
        return
        ;;
      [2-9][0-9][0-9][0-9]|12[0-9][0-9][0-9]|14[0-9][0-9][0-9]|16[0-9][0-9][0-9]|17[0-9][0-9][0-9])
        printf '%s' "TCP"
        return
        ;;
    esac
  fi

  if [ -n "${port}" ] && [ "${port}" != "-" ] && [ "${port}" != "-1" ]; then
    case "${port}" in
      53|67|68|69|123|137|138|161|162|500|514|520|1434|1900|4500|5060|5353|5678|20561|51820)
        printf '%s' "UDP"
        return
        ;;
      *)
        printf '%s' "TCP"
        return
        ;;
    esac
  fi

  printf '%s' "-"
}

function resolvePortDescription() {
  local port="${1:-}"
  local proto="${2:-}"
  local desc="-"

  if [ -z "${port}" ] || [ "${port}" = "-" ] || [ "${port}" = "-1" ]; then
    printf '%s' "-"
    return
  fi

  if [[ "${proto^^}" == *"TCP"* ]]; then
    desc="${PortTCP[${port}]:-}"
  elif [[ "${proto^^}" == *"UDP"* ]]; then
    desc="${PortUDP[${port}]:-}"
  else
    desc="${PortTCP[${port}]:-${PortUDP[${port}]:-}}"
  fi

  if [ -z "${desc}" ] || [ "${desc}" = "-" ]; then
    if [ -r "/etc/services" ]; then
      local proto_lc="${proto,,}"
      [ "${proto_lc}" != "tcp" ] && [ "${proto_lc}" != "udp" ] && proto_lc="tcp"
      local svc_name
      svc_name=$(awk -v p="${port}/${proto_lc}" '$1 !~ /^#/ && $2 == p { print $1; exit }' /etc/services 2>/dev/null)
      if [ -n "${svc_name}" ]; then
        desc="Servicio IANA: ${svc_name}"
      fi
    fi
  fi

  printf '%s' "${desc:--}"
}

function computeLogStats() {
  local log_file="${1:-${OPENCANARY_LOG_FILE:-/var/tmp/opencanary.log}}"
  if [ ! -s "${log_file}" ]; then
    return 0
  fi

  local parsed
  parsed=$(jq -R 'fromjson? // empty' <"${log_file}" | jq -rs '
    map({
      local_time_adjusted: ((.local_time_adjusted // .local_time // "-") | tostring | sub("\\.[0-9]+$"; "")),
      logtype: (if (.logtype == null or .logtype == "") then "-" else (.logtype | tostring) end),
      proto: (if (.logdata.PROTO == null or .logdata.PROTO == "" or .logdata.PROTO == "null") then "-" else (.logdata.PROTO | tostring) end),
      src_host: (if (.src_host == null or .src_host == "") then "-" else (.src_host | tostring) end),
      dst_port: (if (.dst_port == null or .dst_port == "" or .dst_port == -1) then "-" else (.dst_port | tostring) end)
    })
    | .[]
    | [.local_time_adjusted, .logtype, .proto, .src_host, .dst_port]
    | join("\u001f")
  ')

  if [ -z "${parsed}" ]; then
    return 0
  fi

  declare -A sourceIP=()
  declare -A portCount=()
  local first_date=""
  local last_date=""
  local total_risk_events=0

  local local_time_adjusted logtype proto src_host dst_port
  while IFS=$'\x1f' read -r local_time_adjusted logtype proto src_host dst_port; do
    [ -z "${local_time_adjusted}" ] && continue
    [ -z "${first_date}" ] && first_date="${local_time_adjusted}"
    last_date="${local_time_adjusted}"

    if [[ "${logtype}" =~ ^[0-9]+$ ]] && [ "${logtype}" -ge "${LOW_DANGER_MSG_GE_THAN}" ]; then
      proto=$(inferProtocol "${proto}" "${logtype}" "${dst_port}")
      if [ "${src_host}" != "-" ]; then
        sourceIP["${src_host}"]=$(( ${sourceIP["${src_host}"]:-0} + 1 ))
      fi
      if [ "${dst_port}" != "-" ]; then
        local port_key="${dst_port}|${proto}"
        portCount["${port_key}"]=$(( ${portCount["${port_key}"]:-0} + 1 ))
      fi
      total_risk_events=$((total_risk_events + 1))
    fi
  done <<<"${parsed}"

  local summary_keys=("Período Analizado" "Eventos de Riesgo (>= ${LOW_DANGER_MSG_GE_THAN})" "IPs Atacantes Únicas" "Puertos Distintos Atacados")
  local summary_vals=(
    "<code>$(escapeHtml "${first_date}")</code> hasta <code>$(escapeHtml "${last_date}")</code>"
    "<b>${total_risk_events}</b>"
    "<b>${#sourceIP[@]}</b>"
    "<b>${#portCount[@]}</b>"
  )

  local stats_html=""
  stats_html+=$(renderSectionTitle "📊" "Estadística Acumulada de Atacantes")
  stats_html+=$(renderKeyValueTable summary_keys summary_vals)

  if [ ${#sourceIP[@]} -gt 0 ]; then
    local ip_headers=("Origen" "Problemas" "Dueño del IP")
    local ip_widths=("22%" "15%" "63%")
    local ip_rows=""
    local alt_row=false

    while IFS=$'\t' read -r count ip_addr; do
      [ -z "${ip_addr}" ] && continue
      local owner="${KnownUsers[${ip_addr}]:-Desconocido}"
      local cols=(
        "<code>$(escapeHtml "${ip_addr}")</code>"
        "<b>$(escapeHtml "${count}")</b>"
        "$(escapeHtml "${owner}")"
      )
      ip_rows+=$(renderTableRow cols "${alt_row}")
      if [ "${alt_row}" = true ]; then alt_row=false; else alt_row=true; fi
    done < <(for k in "${!sourceIP[@]}"; do printf '%s\t%s\n' "${sourceIP[${k}]}" "${k}"; done | sort -rn -k1)

    stats_html+=$(renderSectionTitle "🎯" "IPs con Más Problemas Causados")
    stats_html+=$(renderTableStart ip_headers ip_widths)
    stats_html+="${ip_rows}"
    stats_html+=$(renderTableEnd)
  fi

  if [ ${#portCount[@]} -gt 0 ]; then
    local port_headers=("Puerto" "Protocolo" "Problemas" "Descripción")
    local port_widths=("14%" "14%" "14%" "58%")
    local port_rows=""
    local alt_row=false

    while IFS=$'\t' read -r count port_key; do
      [ -z "${port_key}" ] && continue
      local p_num="${port_key%%|*}"
      local p_proto="${port_key#*|}"
      local p_desc
      p_desc=$(resolvePortDescription "${p_num}" "${p_proto}")
      local proto_cell="<span style='color:#64748b;'>—</span>"
      if [ -n "${p_proto}" ] && [ "${p_proto}" != "-" ]; then
        proto_cell=$(renderBadge "INFO" "$(escapeHtml "${p_proto}")")
      fi
      local cols=(
        "<code>$(escapeHtml "${p_num}")</code>"
        "${proto_cell}"
        "<b>$(escapeHtml "${count}")</b>"
        "$(escapeHtml "${p_desc}")"
      )
      port_rows+=$(renderTableRow cols "${alt_row}")
      if [ "${alt_row}" = true ]; then alt_row=false; else alt_row=true; fi
    done < <(for k in "${!portCount[@]}"; do printf '%s\t%s\n' "${portCount[${k}]}" "${k}"; done | sort -rn -k1)

    stats_html+=$(renderSectionTitle "🔌" "Puertos Más Atacados")
    stats_html+=$(renderTableStart port_headers port_widths)
    stats_html+="${port_rows}"
    stats_html+=$(renderTableEnd)
  fi

  printf '%s' "${stats_html}"
}

function sendMail() {
  local raw_msg="${1}"
  local dangerLevel="${2:-0}"

  echo "Email => Formatting ..."

  local extracted
  extracted=$(printf '%s' "${raw_msg}" | jq -r '
    map({
      local_time_adjusted: ((.local_time_adjusted // .local_time // "-") | tostring | sub("\\.[0-9]+$"; "")),
      logtype: (if (.logtype == null or .logtype == "") then "-" else (.logtype | tostring) end),
      proto: (if (.logdata.PROTO == null or .logdata.PROTO == "" or .logdata.PROTO == "null") then "-" else (.logdata.PROTO | tostring) end),
      src_host: (if (.src_host == null or .src_host == "") then "-" else (.src_host | tostring) end),
      src_port: (if (.src_port == null or .src_port == "" or .src_port == -1) then "-" else (.src_port | tostring) end),
      dst_host: (if (.dst_host == null or .dst_host == "") then "-" else (.dst_host | tostring) end),
      dst_port: (if (.dst_port == null or .dst_port == "" or .dst_port == -1) then "-" else (.dst_port | tostring) end),
      node_id: (if (.node_id == null or .node_id == "") then "-" else (.node_id | tostring) end),
      logdata: (
        if (.logdata == null or .logdata == "") then "-"
        elif (.logdata | type) == "object" and (.logdata.msg?.logdata? != null) then (.logdata.msg.logdata | tostring)
        elif (.logdata | type) == "object" and ((.logdata.msg? | type) == "string") then .logdata.msg
        elif (.logdata | type) == "object" then
          ([.logdata | to_entries[] | select(.key != "PROTO") | "\(.key): \(.value)"] | if length == 0 then "-" else join(" | ") end)
        else (.logdata | tostring)
        end
      )
    })
    | .[]
    | [.local_time_adjusted, .logtype, .proto, .src_host, .src_port, .dst_host, .dst_port, .node_id, .logdata]
    | join("\u001f")
  ')

  local headers=("Fecha" "Tipo" "Origen" "Destino" "Datos")
  local widths=("12%" "14%" "26%" "24%" "24%")
  local table_rows=""
  local alt_row=false
  local event_count=0

  local badge_status="WARNING"
  local dangerMsg="Baja Importancia"
  local sevLevel="WARNING"
  local targetMail="${reportOpenCanaryLowDangerTo}"
  local notice_box=""

  if [[ "${dangerLevel}" -ne 0 ]]; then
    badge_status="ERROR"
    dangerMsg="Importante!"
    sevLevel="CRITICAL"
    targetMail="${reportOpenCanaryDangerTo}"
  fi

  local local_time_adjusted logtype proto src_host src_port dst_host dst_port node_id logdata
  while IFS=$'\x1f' read -r local_time_adjusted logtype proto src_host src_port dst_host dst_port node_id logdata; do
    [ -z "${local_time_adjusted}" ] && continue
    event_count=$((event_count + 1))

    proto=$(inferProtocol "${proto}" "${logtype}" "${dst_port}")
    local logtype_desc="${LogTypes[${logtype}]:-${logtype}}"
    local port_desc
    port_desc=$(resolvePortDescription "${dst_port}" "${proto}")
    local owner="${KnownUsers[${src_host}]:-Desconocido}"

    local src_endpoint="${src_host}"
    if [ "${src_port}" != "-" ] && [ "${src_port}" != "-1" ]; then
      src_endpoint="${src_host}:${src_port}"
    fi

    local dst_endpoint="${dst_host}"
    if [ "${dst_port}" != "-" ] && [ "${dst_port}" != "-1" ]; then
      dst_endpoint="${dst_host}:${dst_port}"
    fi

    local fecha_cell
    if [[ "${local_time_adjusted}" == *" "* ]]; then
      local f_date="${local_time_adjusted%% *}"
      local f_time="${local_time_adjusted#* }"
      fecha_cell="<div style='white-space:nowrap; font-weight:600;'>$(escapeHtml "${f_date}")</div><div style='white-space:nowrap; color:#64748b; font-size:11px;'>$(escapeHtml "${f_time}")</div>"
    else
      fecha_cell="<div style='white-space:nowrap;'>$(escapeHtml "${local_time_adjusted}")</div>"
    fi

    local tipo_cell
    tipo_cell="$(renderBadge "${badge_status}" "$(escapeHtml "${logtype_desc}")" true)"
    if [ -n "${proto}" ] && [ "${proto}" != "-" ]; then
      tipo_cell+="<div style='margin-top:4px; color:#64748b; font-size:11px;'><b>$(escapeHtml "${proto}")</b></div>"
    fi

    local origen_cell
    if [ "${src_host}" = "-" ] || [ -z "${src_host}" ]; then
      origen_cell="<span style='color:#64748b;'>Sistema local</span>"
    else
      local owner="${KnownUsers[${src_host}]:-}"
      local owner_html="<div style='margin-top:3px; color:#94a3b8; font-size:11px;'><i>IP no inventariada</i></div>"
      if [ -n "${owner}" ]; then
        owner_html="<div style='margin-top:3px; color:#475569; font-size:11px; line-height:1.35;'>$(escapeHtml "${owner}")</div>"
      fi
      origen_cell="<div style='white-space:nowrap; font-weight:700; color:#0f172a;'>$(escapeHtml "${src_host}")</div>"
      if [ "${src_port}" != "-" ] && [ "${src_port}" != "-1" ]; then
        origen_cell+="<div style='white-space:nowrap; color:#64748b; font-size:11px;'>Puerto origen: <b>$(escapeHtml "${src_port}")</b></div>"
      fi
      origen_cell+="${owner_html}"
    fi

    local destino_cell=""
    if [ "${dst_host}" != "-" ] && [ -n "${dst_host}" ]; then
      destino_cell+="<div style='white-space:nowrap; font-weight:700; color:#0f172a;'>$(escapeHtml "${dst_host}")</div>"
    fi
    if [ "${dst_port}" != "-" ] && [ "${dst_port}" != "-1" ]; then
      destino_cell+="<div style='white-space:nowrap; color:#0369a1; font-size:11px; font-weight:700;'>Puerto destino: $(escapeHtml "${dst_port}")</div>"
    fi
    if [ "${port_desc}" != "-" ] && [ -n "${port_desc}" ]; then
      destino_cell+="<div style='margin-top:3px; color:#475569; font-size:11px; line-height:1.35;'>$(escapeHtml "${port_desc}")</div>"
    fi
    if [ -z "${destino_cell}" ]; then
      destino_cell="<span style='color:#64748b;'>$(escapeHtml "${node_id}")</span>"
    fi

    local datos_cell
    if [ "${logdata}" = "-" ] || [ -z "${logdata}" ]; then
      datos_cell="<span style='color:#94a3b8;'>—</span>"
    else
      datos_cell="<span style='font-size:12px; color:#1e293b;'>$(escapeHtml "${logdata}")</span>"
    fi

    local cols=(
      "${fecha_cell}"
      "${tipo_cell}"
      "${origen_cell}"
      "${destino_cell}"
      "${datos_cell}"
    )

    table_rows+=$(renderTableRow cols "${alt_row}")
    if [ "${alt_row}" = true ]; then alt_row=false; else alt_row=true; fi
  done <<<"${extracted}"

  if [[ "${dangerLevel}" -ne 0 ]]; then
    notice_box=$(renderNoticeBox "danger" "Alerta de Seguridad en Honeypot" "Se detectaron <b>${event_count}</b> eventos de prioridad alta en OpenCanary. Revisá las IPs de origen y los puertos objetivo en el detalle.")
  else
    notice_box=$(renderNoticeBox "warning" "Actividad de Baja Prioridad" "Se registraron <b>${event_count}</b> eventos informativos o de baja prioridad en OpenCanary.")
  fi

  local events_section=""
  events_section+=$(renderSectionTitle "🚨" "Eventos Detectados (${event_count})")
  if [ "${event_count}" -gt 0 ]; then
    events_section+=$(renderTableStart headers widths)
    events_section+="${table_rows}"
    events_section+=$(renderTableEnd)
  else
    events_section+=$(renderSubtext "No se pudieron extraer filas válidas del lote de eventos recibido.")
  fi

  local stats_html
  stats_html=$(computeLogStats "${OPENCANARY_LOG_FILE:-/var/tmp/opencanary.log}")

  local body_content="${notice_box}${events_section}${stats_html}"
  local host_label="${deviceHostname:-$(hostname)}"
  local public_ip
  public_ip=$(dig +time=2 +tries=1 +short myip.opendns.com @resolver1.opendns.com 2>/dev/null || echo "Desconocida")
  [ -z "${public_ip}" ] && public_ip="Desconocida"
  local human_date
  human_date=$(date +'%d/%m/%Y %H:%M:%S')

  local full_html
  full_html=$(renderEmailCard "Honeypot: ${dangerMsg}" "${sevLevel}" "${host_label}" "${public_ip}" "${human_date}" "${body_content}")

  if [ -n "${HONEYPOT_DRY_RUN_OUT:-}" ]; then
    printf '%s\n' "${full_html}" > "${HONEYPOT_DRY_RUN_OUT}"
    echo "Email => Dry-run HTML saved to ${HONEYPOT_DRY_RUN_OUT}"
    return 0
  fi

  echo "Email => Sending..."
  sendHtmlEmail "${targetMail}" "Honeypot: ${dangerMsg}" "${full_html}"
  echo "Email => SENT!"
}

function listenerMailer() {
  counterDanger=0
  counterLow=0
  msgDanger="["
  msgLow="["
  echo "Listener Mailer => waiting new line..."
  while read -r line; do
    if [ "$line" = "COMMIT!;" ]; then
      echo "Listener Mailer: COMMIT => arrived"
      if [[ $counterDanger -gt 0 ]]; then
        msgDanger=${msgDanger::-1}
        msgDanger+="]"
        # FORK function and continue
        echo "Listener Mailer: flag 3"
        sendMail "${msgDanger}" "1" &
        msgDanger="["
        counterDanger=0
        #    else
        #      echo "ignoring danger commit"
      fi
      if [[ $counterLow -gt 0 ]]; then
        msgLow=${msgLow::-1}
        msgLow+="]"
        # FORK function and continue
        sendMail "${msgLow}" "0" &
        msgLow="["
        counterLow=0
        #    else
        #      echo "ignoring low commit"
      fi
    else

      # ======= process line =======
      logType=$(jq '.logtype' <<<"${line}")
      logPort=$(jq '.dst_port' <<<"${line}" | tr -d '"')
      logProto=$(jq '.logdata.PROTO' <<<"${line}")

      isLowPriority=0

      #      echo "Listener Mailer: PORT: $logPort"
      #check if log must be low priority or not
      if [[ ${logProto} == *"TCP"* ]]; then
        #        echo "Listener Mailer: TCP DETECTED"
        if [[ $logPort != *"-1"* ]]; then
          #          echo "Listener Mailer: array = ${lowPriorityTCP[${logPort}]}"
          if [[ -n "${lowPriorityTCP[${logPort}]}" ]]; then
            #            echo "Listener Mailer: LOW PRIORITY TCP"
            isLowPriority=1
          fi
        fi
      fi
      if [[ "$logType" -lt "${LOW_DANGER_MSG_GE_THAN}" ]]; then
        isLowPriority=1
      fi

      #analyze if send mail is needed
      if [[ "$isLowPriority" -eq "0" ]]; then
        echo "Listener Mailer: MSG (HIGH) => ${line}"
        # ======= append to DANGER mail =========
        msgDanger+="${line}
"
        counterDanger=$((counterDanger + 1))
        if [[ "$counterDanger" -eq ${MSG_UNTIL_SEND_MAIL} ]]; then
          msgDanger+="]"
          #          echo "${msgDanger}"
          # FORK function and continue
          sendMail "${msgDanger}" "1" &
          msgDanger="["
          counterDanger=0
        else
          msgDanger+=","
        fi
      else
        echo "Listener Mailer: MSG (LOW) => ${line}"
        # ======= append to low mail =========
        msgLow+="${line}
"
        counterLow=$((counterLow + 1))
        if [[ "$counterLow" -eq ${MSG_UNTIL_SEND_MAIL} ]]; then
          msgLow+="]"
          #          echo "${msgLow}"
          # FORK function and continue
          sendMail "${msgLow}" "0" &
          msgLow="["
          counterLow=0
        else
          msgLow+=","
        fi
      fi
    fi
    echo "Listener Mailer => waiting new line..."
  done < <(nc -k -l 127.0.0.1 ${OPEN_CANARY_MAILER_PORT})
}

function openCanaryListener() {
  echo "OpenCanary Listener => waiting new line..."
  while read -r line; do
    printf '%s\n' "${line}" | nc -N -q 0 127.0.0.1 ${OPEN_CANARY_MAILER_PORT}
    echo "OpenCanary Listener => waiting new line..."
  done < <(nc -k -l 127.0.0.1 ${OPEN_CANARY_LISTEN_PORT})
}

if [ "${HONEYPOT_LIB_ONLY:-false}" != "true" ]; then
  periodicCommit &
  listenerMailer &
  openCanaryListener &
  wait
  echo "main thread finished"
fi
