#!/usr/bin/env bash

#
# Copyright (c) 2023-2026. Cooperativa Eléctrica de Venado Tuerto. Autor: Pellegrini Franco Gastón
# Wrapper modular que reutiliza las librerías compartidas de Linux-Automated-Scripts (/opt/systemScripts).
#

includeScriptName="include.sh"

SYSTEM_SCRIPTS_DIR="/opt/systemScripts"
if [ ! -f "${SYSTEM_SCRIPTS_DIR}/sBin/include.sh" ] && [ -n "${LINUX_AUTOMATED_SCRIPTS_DIR:-}" ] && [ -f "${LINUX_AUTOMATED_SCRIPTS_DIR}/systemScripts/sBin/include.sh" ]; then
  SYSTEM_SCRIPTS_DIR="${LINUX_AUTOMATED_SCRIPTS_DIR}/systemScripts"
fi

if [ ! -f "${SYSTEM_SCRIPTS_DIR}/uBin/myLogTools.sh" ] || [ ! -f "${SYSTEM_SCRIPTS_DIR}/sBin/include.sh" ]; then
  echo "[ERROR] No se encontró ${SYSTEM_SCRIPTS_DIR}. Ejecute 'uploadScriptsToServers.sh honeypot' desde developer para instalar las librerías compartidas." >&2
  exit 100
fi

# shellcheck source=/dev/null
source "${SYSTEM_SCRIPTS_DIR}/uBin/myLogTools.sh"
# shellcheck source=/dev/null
source "${SYSTEM_SCRIPTS_DIR}/sBin/include.sh"
