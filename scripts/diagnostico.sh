#!/usr/bin/env bash
#
# Diagnóstico de solo lectura para Ender 2 Pro + Manta E3EZ + CB1.
# No instala paquetes, no descarga código, no reinicia servicios ni modifica archivos.
#
set -u
export LC_ALL=C

section() { printf '\n========== %s ==========\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

section "PLATAFORMA"
if [ -r /etc/os-release ]; then
    . /etc/os-release
    printf 'Sistema: %s\n' "${PRETTY_NAME:-desconocido}"
    printf 'ID: %s | VERSION_ID: %s | CODENAME: %s\n' "${ID:-?}" "${VERSION_ID:-?}" "${VERSION_CODENAME:-?}"
fi
printf 'Kernel: %s\n' "$(uname -r)"
printf 'Arquitectura: %s\n' "$(dpkg --print-architecture 2>/dev/null || uname -m)"
printf 'Hostname: %s\n' "$(hostname -s 2>/dev/null || echo desconocido)"

section "DEVICE TREE"
if [ -r /proc/device-tree/model ]; then
    printf 'Modelo: '
    tr -d '\000' < /proc/device-tree/model
    printf '\n'
else
    echo "Modelo Device Tree no disponible."
fi
if [ -r /proc/device-tree/compatible ]; then
    echo "Compatible:"
    tr '\000' '\n' < /proc/device-tree/compatible | sed 's/^/  - /'
else
    echo "Compatible Device Tree no disponible."
fi

section "SERVICIOS"
for service in klipper klipper-mcu moonraker KlipperScreen moonraker-obico crowsnest sonar; do
    if have systemctl; then
        state="$(systemctl is-active "$service" 2>/dev/null || true)"
        enabled="$(systemctl is-enabled "$service" 2>/dev/null || true)"
        printf '%-20s active=%-12s enabled=%s\n' "$service" "${state:-unknown}" "${enabled:-unknown}"
    fi
done

section "KLIPPER"
KLIPPER_DIR="${HOME}/klipper"
if [ -d "$KLIPPER_DIR/.git" ] && have git; then
    printf 'Directorio: %s\n' "$KLIPPER_DIR"
    printf 'Versión: '
    git -C "$KLIPPER_DIR" describe --always --tags 2>/dev/null || echo "no disponible"
    printf 'Commit: '
    git -C "$KLIPPER_DIR" log -1 --format='%H %cs %s' 2>/dev/null || echo "no disponible"
    printf 'Estado: '
    git -C "$KLIPPER_DIR" status --short --branch 2>/dev/null || echo "no disponible"
else
    echo "No se encontró el repositorio Git en ~/klipper."
fi

section "MOONRAKER / IMPRESORA"
if have curl; then
    INFO="$(curl --fail --silent --show-error --max-time 4 http://127.0.0.1:7125/printer/info 2>/dev/null || true)"
    if [ -n "$INFO" ] && have python3; then
        printf '%s' "$INFO" | python3 -c '
import json, sys
try:
    d = json.load(sys.stdin).get("result", {})
    for k in ("state", "state_message", "software_version", "klipper_path", "python_path"):
        if k in d:
            print(f"{k}: {d[k]}")
except Exception as exc:
    print(f"No se pudo interpretar la respuesta: {exc}")
'
    else
        echo "Moonraker no respondió a /printer/info."
    fi
else
    echo "curl no está instalado; se omite la consulta API."
fi

section "MCU SERIE"
if [ -d /dev/serial/by-id ]; then
    find /dev/serial/by-id -maxdepth 1 -type l -printf '%f -> %l\n' 2>/dev/null | sort
else
    echo "/dev/serial/by-id no existe."
fi

section "VERSIONES DE SERVICIOS GIT (SI EXISTEN)"
for dir in "$HOME/moonraker" "$HOME/mainsail-config" "$HOME/crowsnest" "$HOME/KlipperScreen"; do
    if [ -d "$dir/.git" ] && have git; then
        echo "===== $dir ====="
        git -C "$dir" describe --always --tags 2>/dev/null || true
        git -C "$dir" log -1 --format='%H %cs %s' 2>/dev/null || true
        git -C "$dir" status --short --branch 2>/dev/null || true
    fi
done

section "FIN"
echo "Diagnóstico de solo lectura terminado. Revisa la salida antes de compartirla."
