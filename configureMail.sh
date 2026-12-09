#!/usr/bin/env bash
#
# Copyright (c) 2023-2026. Cooperativa Eléctrica de Venado Tuerto. Autor: Pellegrini Franco Gastón
#
configureMailScriptName="configureMail.sh"

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)

if [ -z ${includeScriptName+x} ]; then
  source "${SCRIPT_DIR}/include.sh"
fi

if [[ $(/usr/bin/id -u) -ne 0 ]]; then
  echoError "user" "not running as root"
  exit 1
fi

echoInfo "script" "* Configuring Mail via /opt/systemScripts/sBin/configureMsmtp.sh *"
bash "${SYSTEM_SCRIPTS_DIR}/sBin/configureMsmtp.sh" "$@"
