#!/usr/bin/env bash
#
# update_system.sh — staged maintenance orchestrator for Ender 2 Pro / CB1.
#
# --check  : read-only platform, service and MCU checks.
# --update : verified backup, Manta USB-DFU flash, then CB1 MCU.
# The Manta flash uses Klipper's make flash/flash_usb.py path; no SD card needed.
# Application components remain managed by Mainsail Update Manager.

set -Eeuo pipefail
export LC_ALL=C
umask 077

HOME_DIR="${HOME:-/home/biqu}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TEST_MODE="${UPDATE_SYSTEM_TEST_MODE:-0}"

# Test-only dependency injection is accepted only inside CI and never as root.
# Production defaults remain fixed to the real CB1 paths and local Moonraker.
if [[ "$TEST_MODE" == 1 ]]; then
    [[ "${CI:-}" == true && "$EUID" -ne 0 ]] ||
        { printf 'ERROR: test mode is restricted to non-root CI runs.\n' >&2; exit 1; }
    OS_RELEASE_FILE="${UPDATE_SYSTEM_OS_RELEASE_FILE:?Missing test OS release fixture}"
    DEVICE_TREE_MODEL_FILE="${UPDATE_SYSTEM_DEVICE_TREE_MODEL_FILE:?Missing test Device Tree model fixture}"
    DEVICE_TREE_COMPATIBLE_FILE="${UPDATE_SYSTEM_DEVICE_TREE_COMPATIBLE_FILE:?Missing test Device Tree compatible fixture}"
    SERIAL_BY_ID_DIR="${UPDATE_SYSTEM_SERIAL_DIR:?Missing test serial directory}"
    BACKUP_SCRIPT="${UPDATE_SYSTEM_BACKUP_SCRIPT:?Missing test system backup mock}"
    USER_BACKUP_SCRIPT="${UPDATE_SYSTEM_USER_BACKUP_SCRIPT:?Missing test user backup mock}"
    FIRMWARE_MANAGER="${UPDATE_SYSTEM_FIRMWARE_MANAGER:?Missing test firmware manager mock}"
    MANTA_FLASHER="${UPDATE_SYSTEM_MANTA_FLASHER:?Missing test Manta DFU flasher mock}"
    CB1_INSTALLER="${UPDATE_SYSTEM_CB1_INSTALLER:?Missing test CB1 installer mock}"
    MOONRAKER="${UPDATE_SYSTEM_MOONRAKER:?Missing test Moonraker URL}"
else
    OS_RELEASE_FILE="/etc/os-release"
    DEVICE_TREE_MODEL_FILE="/proc/device-tree/model"
    DEVICE_TREE_COMPATIBLE_FILE="/proc/device-tree/compatible"
    SERIAL_BY_ID_DIR="/dev/serial/by-id"
    BACKUP_SCRIPT="$SCRIPT_DIR/backup_system.sh"
    USER_BACKUP_SCRIPT="$SCRIPT_DIR/backup.sh"
    FIRMWARE_MANAGER="$SCRIPT_DIR/firmware_manager.sh"
    MANTA_FLASHER="$SCRIPT_DIR/flash_manta_dfu.sh"
    CB1_INSTALLER="$SCRIPT_DIR/install_cb1_mcu.sh"
    MOONRAKER="http://127.0.0.1:7125"
    CB1_MCU_BIN="/usr/local/bin/klipper_mcu"
fi
if [[ "$TEST_MODE" == 1 ]]; then
    CB1_MCU_BIN="${UPDATE_SYSTEM_CB1_MCU_BIN:-$HOME_DIR/.mock-klipper_mcu-test}"
    ARCHITECTURE_OVERRIDE="${UPDATE_SYSTEM_ARCHITECTURE:?Missing test architecture}"
else
    ARCHITECTURE_OVERRIDE="$(dpkg --print-architecture)"
fi

FIRMWARE_ROOT="${FIRMWARE_ROOT:-$HOME_DIR/klipper-firmware}"
STATE_DIR="$FIRMWARE_ROOT/update-state"
STATE_FILE="$STATE_DIR/phase"

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
section() { printf '\n========== %s ==========\n' "$1"; }

usage() {
    cat <<'HELP'
Uso:
  bash scripts/update_system.sh                 # abrir menú interactivo
  bash scripts/update_system.sh --menu
  bash scripts/update_system.sh --check-platform
  bash scripts/update_system.sh --check
  bash scripts/update_system.sh --update         # avanzar una fase
  bash scripts/update_system.sh --update-all     # ciclo completo supervisado
  bash scripts/update_system.sh --recover-manta-dfu /ruta/al/log-dfu.log
  bash scripts/update_system.sh --help

--check-platform
  Comprueba Debian 12/13, Device Tree CB1, arquitectura ARM64 y la MCU STM32G0B1.
  No necesita que Klipper esté listo y no modifica nada.

--check
  Comprueba plataforma, servicios, estado de impresión y comunicación MCU.
  No descarga índices, no instala paquetes, no compila ni modifica archivos.

--update
  Avanza una sola etapa del ciclo guardado. Repite el comando para continuar.

--update-all
  Ejecuta en una sola sesión supervisada todas las fases pendientes:
  backup, build/DFU Manta, pausa de verificación Mainsail e instalación
  MCU Linux CB1. No ejecuta operaciones APT. Conserva confirmaciones específicas
  en cada operación de riesgo. Si una fase falla, se detiene y conserva el estado.

--menu (o ejecutar sin argumentos)
  Abre el menú interactivo. La opción 1 ejecuta --update-all.

La fase se guarda en ~/klipper-firmware/update-state/phase.
No borres ni edites ese estado. Si queda en MANTA_DFU_FLASHING, no repitas
el flasheo: revisa el log y utiliza --recover-manta-dfu solo cuando las
evidencias de descarga completa y Klipper READY se hayan confirmado.
El flasheo DFU de la Manta se realiza por USB; no requiere microSD ni pulsar botones.
No reinicia el CB1.
Klipper Host, Moonraker, Mainsail, Crowsnest y KlipperScreen se actualizan por
separado desde Mainsail > Update Manager. Este script programa únicamente las
dos MCU: STM32G0B1 de la Manta y MCU Linux del CB1. No ejecuta APT ni actualiza
Debian, Armbian, kernel, Device Tree o U-Boot.

IMPORTANTE: úsalo solo en el hardware indicado y con supervisión presencial.
HELP
}

section() { printf '\n========== %s ==========\n' "$1"; }

check_platform() {
    [[ "$EUID" -ne 0 ]] || die "Ejecuta como usuario biqu, no con sudo delante de todo el script."
    [[ -r "$OS_RELEASE_FILE" ]] || die "No se puede leer $OS_RELEASE_FILE."
    # shellcheck disable=SC1091
    source "$OS_RELEASE_FILE"
    case "${VERSION_CODENAME:-}:${VERSION_ID:-}" in
        bookworm:12|trixie:13)
            printf 'Distribución admitida por el actualizador: Debian %s (%s).\n' "${VERSION_ID:-?}" "$VERSION_CODENAME"
            ;;
        *)
            die "Distribución no admitida o incoherente: ${VERSION_CODENAME:-desconocida} / ${VERSION_ID:-desconocida}. Se admiten Debian 12 Bookworm y Debian 13 Trixie."
            ;;
    esac
    [[ "${ID:-}" == debian || "${ID:-}" == armbian ]] ||
        die "Identidad de distribución no reconocida como Debian/Armbian: ${ID:-desconocida}."

    # Accept either the vendor OS identity or a positive hardware identity from
    # the Device Tree. Do not infer the board from hostname or generic H616 SoC.
    local device_tree_model="" compatible="" cb1_detected=0
    if [[ -r "$DEVICE_TREE_MODEL_FILE" ]]; then
        IFS= read -r -d '' device_tree_model < "$DEVICE_TREE_MODEL_FILE" || true
    fi
    if [[ "${ID:-}" == bigtreetech-cb1 || "${PRETTY_NAME:-}" == *BIGTREETECH-CB1* ]]; then
        cb1_detected=1
    elif [[ "$device_tree_model" == "BigTreeTech CB1" && -n "$device_tree_model" ]]; then
        cb1_detected=1
    elif [[ -r "$DEVICE_TREE_COMPATIBLE_FILE" ]]; then
        while IFS= read -r -d '' compatible; do
            if [[ "$compatible" == "bigtreetech,cb1" ]]; then
                cb1_detected=1
                break
            fi
        done < "$DEVICE_TREE_COMPATIBLE_FILE"
    fi
    [[ "$cb1_detected" == 1 ]] ||
        die "No se pudo identificar BIGTREETECH CB1 mediante os-release o Device Tree."
    [[ "$ARCHITECTURE_OVERRIDE" == arm64 ]] || die "Se requiere arquitectura arm64 (detectada: $ARCHITECTURE_OVERRIDE)."
    local -a manta_devices=()
    mapfile -t manta_devices < <(find "$SERIAL_BY_ID_DIR" -maxdepth 1 -type l -name 'usb-Klipper_stm32g0b1xx*' -print 2>/dev/null | sort)
    (("${#manta_devices[@]}" == 1)) ||
        die "Se esperaba exactamente una MCU Klipper STM32G0B1; detectadas: ${#manta_devices[@]}."
    local manta="${manta_devices[0]}"
    printf 'Plataforma: %s / %s / arm64\n' "${PRETTY_NAME:-${ID:-unknown}}" "$VERSION_CODENAME"
    [[ -n "$device_tree_model" ]] && printf 'Device Tree: %s\n' "$device_tree_model"
    printf 'Manta: %s\n' "$manta"
}

check_rt_group_scheduler() {
    local config_line="" runtime="" sysctl_file="/etc/sysctl.d/10-disable-rt-group-limit.conf"
    if [[ -r /proc/config.gz ]]; then
        config_line="$(zgrep -m1 -E '^(CONFIG_RT_GROUP_SCHED=y|# CONFIG_RT_GROUP_SCHED is not set)' /proc/config.gz || true)"
    elif [[ -r "/boot/config-$(uname -r)" ]]; then
        config_line="$(grep -m1 -E '^(CONFIG_RT_GROUP_SCHED=y|# CONFIG_RT_GROUP_SCHED is not set)' "/boot/config-$(uname -r)" || true)"
    else
        die "No se puede leer la configuración del kernel para comprobar CONFIG_RT_GROUP_SCHED."
    fi
    case "$config_line" in
        CONFIG_RT_GROUP_SCHED=y)
            runtime="$(cat /proc/sys/kernel/sched_rt_runtime_us 2>/dev/null || true)"
            [[ "$runtime" == "-1" ]] || die "CONFIG_RT_GROUP_SCHED=y y sched_rt_runtime_us=$runtime. Aplica: sudo sysctl -w kernel.sched_rt_runtime_us=-1"
            [[ -r "$sysctl_file" ]] || die "El ajuste RT no es persistente. Crea $sysctl_file con la línea exacta: kernel.sched_rt_runtime_us = -1"
            grep -Fqx 'kernel.sched_rt_runtime_us = -1' "$sysctl_file" || die "El archivo $sysctl_file no contiene la línea exacta: kernel.sched_rt_runtime_us = -1"
            echo "CONFIG_RT_GROUP_SCHED=y; límite RT desactivado y ajuste persistente verificado."
            ;;
        "# CONFIG_RT_GROUP_SCHED is not set")
            echo "CONFIG_RT_GROUP_SCHED desactivado en el kernel; no requiere ajuste RT global."
            ;;
        *)
            die "No se pudo determinar CONFIG_RT_GROUP_SCHED en la configuración del kernel."
            ;;
    esac
}

check_health() {
    local require_build_tools="${1:-1}"
    local audit available_kb service state info stats cmd
    local -a required_commands=(dpkg timeout curl python3 systemctl sha256sum)
    if [[ "$require_build_tools" == 1 ]]; then
        required_commands+=(git make sudo find)
    else
        required_commands+=(find)
    fi
    required_commands+=(uname zgrep)
    for cmd in "${required_commands[@]}"; do
        command -v "$cmd" >/dev/null || die "Falta el comando requerido: $cmd"
    done
    check_rt_group_scheduler
    audit="$(dpkg --audit 2>&1)" || die "dpkg --audit falló: $audit"
    [[ -z "$audit" ]] || die "DPKG necesita reparación antes de continuar: $audit"
    available_kb="$(df -Pk / | awk 'NR==2 {print $4}')"
    [[ "$available_kb" =~ ^[0-9]+$ ]] && (( available_kb >= 1048576 )) ||
        die "Se requiere al menos 1 GiB libre en /."
    for service in klipper klipper-mcu moonraker; do
        state="$(systemctl is-active "$service" 2>/dev/null || true)"
        [[ "$state" == active ]] || die "$service no está activo (estado: ${state:-unknown})."
    done
    info="$(curl --fail --silent --show-error --max-time 5 "$MOONRAKER/printer/info")" ||
        die "Moonraker no responde en /printer/info."
    stats="$(curl --fail --silent --show-error --max-time 5 "$MOONRAKER/printer/objects/query?print_stats=state")" ||
        die "No se pudo consultar print_stats."
    python3 -c 'import json,sys; sys.exit(0 if json.load(sys.stdin).get("result",{}).get("state")=="ready" else 1)' <<< "$info" ||
        die "Klipper no está ready."
    python3 -c 'import json,sys; s=json.load(sys.stdin).get("result",{}).get("status",{}).get("print_stats",{}).get("state"); print("Estado impresión:",s); sys.exit(0 if s in ("standby","complete","cancelled") else 1)' <<< "$stats" ||
        die "La impresora está imprimiendo, pausada o en estado ambiguo."
}

check_realtime_scheduler() {
    local output
    output="$(sudo python3 -c '
import os
import sys

policy = os.sched_getscheduler(0)
parameters = os.sched_getparam(0)
priority = os.sched_get_priority_max(os.SCHED_FIFO) // 2
try:
    os.sched_setscheduler(0, os.SCHED_FIFO, os.sched_param(priority))
except OSError as exc:
    print(f"SCHED_FIFO rechazado: errno={exc.errno}: {exc.strerror}", file=sys.stderr)
    sys.exit(1)

try:
    os.sched_setscheduler(0, policy, parameters)
except OSError as exc:
    print(f"No se pudo restaurar la política original: errno={exc.errno}: {exc.strerror}", file=sys.stderr)
    sys.exit(2)

print("SCHED_FIFO disponible a prioridad Klipper; política original restaurada.")
' 2>&1)" || die "El kernel/entorno no permite la planificación en tiempo real que necesita Klipper. Se cancela antes del backup o firmware. Detalle: $output"
    printf '%s\n' "$output"
}

get_state() {
    [[ -f "$STATE_FILE" ]] && cat "$STATE_FILE" || printf 'START'
}

manifest_value() {
    local key="$1" manifest="$2"
    [[ -s "$manifest" ]] || return 1
    awk -F= -v wanted="$key" '$1 == wanted {sub(/^[^=]*=/, ""); print; exit}' "$manifest"
}

manta_artifact_already_installed() {
    local artifact="$1" artifact_dir previous_dir current_commit previous_commit
    local current_config previous_config short_commit log_file loaded_line
    local artifact_root="$FIRMWARE_ROOT/artifacts/manta"

    [[ -L "$artifact_root/previous" ]] || return 1
    previous_dir="$(readlink -f -- "$artifact_root/previous" 2>/dev/null || true)"
    artifact_dir="$(dirname -- "$artifact")"
    [[ -n "$previous_dir" && -s "$previous_dir/manifest.txt" && -s "$artifact_dir/manifest.txt" ]] || return 1

    current_commit="$(manifest_value source_commit "$artifact_dir/manifest.txt" 2>/dev/null || true)"
    previous_commit="$(manifest_value source_commit "$previous_dir/manifest.txt" 2>/dev/null || true)"
    current_config="$(manifest_value config_sha256 "$artifact_dir/manifest.txt" 2>/dev/null || true)"
    previous_config="$(manifest_value config_sha256 "$previous_dir/manifest.txt" 2>/dev/null || true)"
    [[ -n "$current_commit" && "$current_commit" == "$previous_commit" &&
       -n "$current_config" && "$current_config" == "$previous_config" ]] || return 1

    short_commit="${current_commit:0:8}"
    log_file="$HOME_DIR/printer_data/logs/klippy.log"
    [[ -s "$log_file" ]] || return 1
    loaded_line="$(grep -E "^Loaded MCU 'mcu' .*\\(v" "$log_file" | tail -n 1 || true)"
    [[ -n "$loaded_line" && "$loaded_line" == *"$short_commit"* ]]
}

set_state() {
    local next="$1" tmp
    mkdir -p "$STATE_DIR"
    chmod 700 "$FIRMWARE_ROOT" "$STATE_DIR"
    tmp="$(mktemp "$STATE_DIR/.phase.XXXXXX")" || die "No se pudo crear el estado temporal."
    if ! printf '%s\n' "$next" > "$tmp"; then
        rm -f -- "$tmp"
        die "No se pudo escribir el estado temporal."
    fi
    chmod 600 "$tmp"
    mv -f -- "$tmp" "$STATE_FILE" || {
        rm -f -- "$tmp"
        die "No se pudo guardar la fase $next."
    }
}
ensure_profile() {
    local profile="$1" config
    if [[ "$profile" == manta ]]; then
        config="$FIRMWARE_ROOT/profiles/manta-stm32g0b1/.config"
    else
        config="$FIRMWARE_ROOT/profiles/cb1-linux/.config"
    fi
    if [[ ! -s "$config" ]]; then
        section "CONFIGURAR PERFIL $profile"
        bash "$FIRMWARE_MANAGER" --configure "$profile"
    else
        echo "Perfil $profile existente: se conserva su configuración validada."
    fi
}

prepare_manta_phase() {
    local artifact
    section "PREPARACIÓN FIRMWARE MANTA PARA DFU"
    check_health 1
    ensure_profile manta
    bash "$FIRMWARE_MANAGER" --build manta
    artifact="$(readlink -f "$FIRMWARE_ROOT/artifacts/manta/current/klipper-manta-stm32g0b1.bin")"
    [[ -s "$artifact" ]] || die "No se encuentra el artefacto Manta compilado."
    bash "$MANTA_FLASHER" --check "$artifact"
    set_state MANTA_DFU_PENDING
    echo
    echo "FIRMWARE MANTA COMPILADO Y VALIDADO."
    echo "En la siguiente ejecución se solicitará autorización para flashear por USB DFU."
    echo "No se ha detenido Klipper ni se ha escrito firmware todavía."
}

flash_manta_phase() {
    local artifact answer
    section "FLASHEO DIRECTO MANTA POR USB DFU"
    check_health 1
    artifact="$(readlink -f "$FIRMWARE_ROOT/artifacts/manta/current/klipper-manta-stm32g0b1.bin")"
    [[ -s "$artifact" ]] || die "No se encuentra el artefacto Manta compilado."
    bash "$MANTA_FLASHER" --check "$artifact"
    if manta_artifact_already_installed "$artifact"; then
        echo "La Manta ya ejecuta el mismo commit Klipper y el mismo perfil de compilación."
        echo "Se omite el flasheo DFU; no se reescribe firmware idéntico."
        set_state MANTA_VERIFIED
        return 0
    fi
    read -r -p "Escribe exactamente FLASH MANTA DFU para detener Klipper y programar la Manta: " answer
    [[ "$answer" == "FLASH MANTA DFU" ]] || die "Flasheo DFU cancelado; se conserva la fase pendiente."
    set_state MANTA_DFU_FLASHING
    bash "$MANTA_FLASHER" --flash "$artifact" ||
        die "El intento DFU no se ha podido verificar. Se conserva MANTA_DFU_FLASHING para revisión; no se continuará con el CB1."
    check_health 1
    set_state MANTA_VERIFIED
    echo
    echo "MANTA DFU COMPLETADO; Klipper vuelve a READY."
    echo "Pausa de seguridad: revisa Mainsail antes de continuar."
    echo "Cuando confirmes el estado, ejecuta de nuevo: bash scripts/update_system.sh --update"
}

install_cb1_phase() {
    local artifact
    section "FIRMWARE MCU LINUX CB1"
    check_health 1
    ensure_profile cb1
    bash "$FIRMWARE_MANAGER" --build cb1
    artifact="$(readlink -f "$FIRMWARE_ROOT/artifacts/cb1/current/klipper-mcu-cb1")"
    [[ -s "$artifact" && -x "$artifact" ]] || die "No se encuentra el ejecutable CB1 compilado."
    local artifact_hash installed_hash
    artifact_hash="$(sha256sum "$artifact" | awk '{print $1}')"
    if [[ -f "$CB1_MCU_BIN" ]]; then
        installed_hash="$(sha256sum "$CB1_MCU_BIN" | awk '{print $1}')"
    else
        installed_hash=""
    fi
    if [[ -n "$installed_hash" && "$installed_hash" == "$artifact_hash" ]]; then
        echo "La MCU Linux CB1 ya utiliza exactamente este ejecutable (SHA256 coincidente)."
        echo "Se omite la sustitución; no se reinician servicios innecesariamente."
    else
        # The installer explicitly requires EUID 0; keep the orchestrator itself unprivileged.
        sudo bash "$CB1_INSTALLER" "$artifact"
    fi
    set_state COMPLETE
    echo "ACTUALIZACIÓN DE FIRMWARE COMPLETADA. No se ha reiniciado el CB1."
    echo "Comprueba Mainsail, sensores, BLTouch y realiza las pruebas funcionales de forma supervisada."
}

run_check() {
    section "COMPROBACIÓN PREVIA — SOLO LECTURA"
    check_platform
    check_health 0
    local serial
    serial="$(find "$SERIAL_BY_ID_DIR" -maxdepth 1 -type l -name '*stm32g0b1xx*' -print -quit 2>/dev/null || true)"
    [[ -n "$serial" ]] || die "No se detecta la Manta STM32G0B1."
    printf 'Manta detectada: %s\n' "$serial"
    printf 'Fase guardada: %s\n' "$(get_state)"
    echo "COMPROBACIÓN COMPLETADA: no se han realizado cambios."
}

recover_manta_dfu() {
    local log artifact answer
    [[ "$(get_state)" == MANTA_DFU_FLASHING ]] ||
        die "La recuperación solo se admite cuando la fase guardada es MANTA_DFU_FLASHING."
    [[ "$#" -eq 1 ]] || die "Uso: --recover-manta-dfu /ruta/al/log-dfu.log"

    log="$(readlink -f -- "$1" 2>/dev/null || true)"
    [[ -n "$log" && -f "$log" && -s "$log" ]] ||
        die "No existe el log DFU indicado."
    case "$log" in
        "$FIRMWARE_ROOT"/update-logs/manta-dfu-*.log) ;;
        *) die "El log debe estar dentro de $FIRMWARE_ROOT/update-logs y tener nombre manta-dfu-*.log." ;;
    esac

    # Accept only proof that the STM32G0B1 payload was downloaded at the
    # configured 8 KiB bootloader offset. Runtime READY is checked separately.
    grep -Fq 'Downloading element to address = 0x08002000' "$log" ||
        die "El log no demuestra escritura en la dirección esperada 0x08002000."
    grep -Fq 'Download done.' "$log" ||
        die "El log no contiene la confirmación de fin de descarga DFU."
    grep -Fq 'File downloaded successfully' "$log" ||
        die "El log no confirma que dfu-util completó la descarga."

    section "RECUPERACIÓN DE ESTADO TRAS DFU"
    check_platform
    check_health 1
    artifact="$(readlink -f "$FIRMWARE_ROOT/artifacts/manta/current/klipper-manta-stm32g0b1.bin")"
    [[ -s "$artifact" ]] || die "No se encuentra el artefacto Manta validado."
    bash "$MANTA_FLASHER" --check "$artifact"

    printf 'Evidencia DFU: %s\n' "$log"
    echo "La descarga terminó y la Manta vuelve a estar comunicada; Klipper está READY."
    echo "Esta recuperación no detiene servicios ni vuelve a escribir firmware."
    read -r -p "Escribe exactamente MANTA DFU RECUPERADO para avanzar a MANTA_VERIFIED: " answer
    [[ "$answer" == "MANTA DFU RECUPERADO" ]] ||
        die "No se confirma la recuperación; la fase MANTA_DFU_FLASHING se conserva."

    set_state MANTA_VERIFIED
    echo "Fase actualizada a MANTA_VERIFIED. No se ha repetido el flasheo."
    echo "Revisa Mainsail y, cuando esté todo correcto, ejecuta: bash scripts/update_system.sh --update"
}

run_update() {
    local phase
    phase="$(get_state)"
    if [[ "$phase" == MANTA_DFU_FLASHING ]]; then
        die "Un intento DFU anterior quedó interrumpido o no se verificó. No se repetirá automáticamente. Comprueba el estado de la Manta, dfu-util y Klipper; conserva esta fase para revisión."
    fi
    check_platform
    if [[ "$phase" == COMPLETE ]]; then
        check_health 0
    else
        check_health 1
        [[ -x "$FIRMWARE_MANAGER" || -f "$FIRMWARE_MANAGER" ]] || die "Falta firmware_manager.sh."
        [[ -f "$MANTA_FLASHER" ]] || die "Falta flash_manta_dfu.sh."
        [[ -f "$CB1_INSTALLER" ]] || die "Falta install_cb1_mcu.sh."
    fi
    case "$phase" in
        START)
            section "BACKUP Y PREPARACIÓN DE FIRMWARE"
            [[ -f "$USER_BACKUP_SCRIPT" ]] || die "No se encuentra scripts/backup.sh."
            [[ -f "$BACKUP_SCRIPT" ]] || die "No se encuentra scripts/backup_system.sh."
            sudo -v
            check_realtime_scheduler
            bash "$USER_BACKUP_SCRIPT" || die "El backup de usuario falló; no se continuará."
            sudo bash "$BACKUP_SCRIPT" || die "El backup privilegiado falló; no se continuará."
            set_state FIRMWARE_PREPARED
            phase=FIRMWARE_PREPARED
            ;;
        APT_COMPLETED)
            # Backward compatibility: the previous release used this phase
            # after backup/APT. The firmware-only updater never runs APT.
            set_state FIRMWARE_PREPARED
            phase=FIRMWARE_PREPARED
            ;;
        APT_INSTALLING)
            die "El estado heredado APT_INSTALLING requiere revisar dpkg antes de actualizar firmware. No se realizará ninguna operación."
            ;;
        FIRMWARE_PREPARED)
            ;;
        MANTA_DFU_PENDING|MANTA_WAITING_FOR_MANUAL_FLASH)
            ;;
        MANTA_VERIFIED)
            ;;
        COMPLETE)
            echo "Este ciclo ya figura como COMPLETADO. No se repite."
            exit 0
            ;;
        *) die "Estado de actualización desconocido ('$phase'). No se modifica; solicita revisión." ;;
    esac

    case "$phase" in
        FIRMWARE_PREPARED) prepare_manta_phase ;;
        MANTA_DFU_PENDING|MANTA_WAITING_FOR_MANUAL_FLASH) flash_manta_phase ;;
        MANTA_VERIFIED) install_cb1_phase ;;
    esac
}

run_update_all() {
    local phase previous_phase next_phase answer

    phase="$(get_state)"
    if [[ "$phase" == COMPLETE ]]; then
        check_platform
        check_health 1
        echo "El ciclo anterior figura como COMPLETE."
        echo "Se volverán a comprobar las dos MCU y se omitirá la programación"
        echo "cuando el firmware instalado ya coincida con el artefacto esperado."
        read -r -p "Escribe exactamente INICIAR NUEVO CICLO para continuar: " answer
        [[ "$answer" == "INICIAR NUEVO CICLO" ]] ||
            { echo "Nuevo ciclo cancelado; no se ha modificado el estado."; return 0; }
        set_state START
    fi

    while true; do
        phase="$(get_state)"
        case "$phase" in
            COMPLETE)
                check_health 0
                echo
                echo "========== ACTUALIZACIÓN DE FIRMWARE COMPLETA =========="
                echo "Manta y MCU Linux CB1 han finalizado o ya estaban actualizados."
                echo "No se ha reiniciado el CB1."
                return 0
                ;;
            MANTA_VERIFIED)
                echo
                echo "La Manta está comunicando y Klipper ha vuelto a READY."
                echo "Revisa Mainsail antes de continuar con el ejecutable MCU del CB1."
                read -r -p "Escribe exactamente MANTA VERIFICADA para continuar: " answer
                [[ "$answer" == "MANTA VERIFICADA" ]] ||
                    { echo "Proceso pausado en MANTA_VERIFIED. Puedes reanudar desde el menú."; return 0; }
                ;;
            MANTA_DFU_FLASHING)
                die "El intento DFU anterior requiere verificación/recuperación explícita. No se repetirá automáticamente."
                ;;
        esac

        previous_phase="$phase"
        run_update
        next_phase="$(get_state)"
        [[ "$next_phase" != "$previous_phase" ]] ||
            die "La fase no avanzó ($phase). Se detiene para evitar un bucle; revisa la salida y el estado guardado."
    done
}

maintenance_menu() {
    local choice
    while true; do
        cat <<'MENU'

========================================================
 Ender 2 Pro — Mantenimiento de firmware Klipper
 BIGTREETECH Manta E3EZ (STM32G0B1) + CB1
========================================================
 1) ACTUALIZAR FIRMWARE — Manta STM32 + MCU Linux CB1
 2) Comprobación previa (solo lectura)
 3) Diagnóstico del sistema
 4) Estado de firmware y perfiles
 5) Ayuda paso a paso
 6) Salir

Klipper Host, Moonraker, Mainsail, Crowsnest y KlipperScreen se actualizan por
separado desde Mainsail > Update Manager. Este script programa únicamente las
dos MCU: STM32G0B1 de la Manta y MCU Linux del CB1. No ejecuta APT ni actualiza
Debian, Armbian, kernel, Device Tree o U-Boot.
MENU
        read -r -p "Selecciona una opción: " choice || return 0
        case "$choice" in
            1) run_update_all ;;
            2) run_check ;;
            3)
                [[ -f "$SCRIPT_DIR/diagnostico.sh" ]] || die "No se encuentra scripts/diagnostico.sh."
                bash "$SCRIPT_DIR/diagnostico.sh"
                ;;
            4)
                [[ -f "$FIRMWARE_MANAGER" ]] || die "No se encuentra firmware_manager.sh."
                bash "$FIRMWARE_MANAGER" --status
                ;;
            5)
                cat <<'HELP'

AYUDA RÁPIDA
1. Este actualizador solo programa la Manta STM32G0B1 y la MCU Linux del CB1.
2. No actualiza Klipper Host, Moonraker, frontends, Debian ni kernel.
3. Abre Mainsail > Update Manager para revisar esas otras actualizaciones.
4. Espera a que Mainsail indique Ready y la impresora esté inactiva.
5. En SSH: cd ~/Ender2-PRO-Klipper
6. Ejecuta: bash scripts/update_system.sh
7. Selecciona primero 2 (comprobación previa).
8. Si pasa, vuelve al menú y selecciona 1.
9. Lee cada confirmación; al concluir revisa Mainsail, sensores y movimientos de forma supervisada.

No antepongas sudo al comando completo. No apagues el CB1 durante el proceso.
Consulta docs/maintenance/actualizador.md para instrucciones completas.
HELP
                ;;
            6) echo "Saliendo del actualizador."; return 0 ;;
            *) echo "Opción no válida. Selecciona 1, 2, 3, 4, 5 o 6." >&2 ;;
        esac
    done
}

case "${1:-}" in
    --help|-h) [[ $# -eq 1 ]] || die "Argumentos adicionales no permitidos."; usage ;;
    --menu) [[ $# -eq 1 ]] || die "Argumentos adicionales no permitidos."; maintenance_menu ;;
    --check) [[ $# -eq 1 ]] || die "Argumentos adicionales no permitidos."; run_check ;;
    --check-platform) [[ $# -eq 1 ]] || die "Argumentos adicionales no permitidos."; check_platform ;;
    --update) [[ $# -eq 1 ]] || die "Argumentos adicionales no permitidos."; run_update ;;
    --update-all) [[ $# -eq 1 ]] || die "Argumentos adicionales no permitidos."; run_update_all ;;
    --recover-manta-dfu) [[ $# -eq 2 ]] || die "Uso: --recover-manta-dfu /ruta/al/log-dfu.log"; recover_manta_dfu "$2" ;;
    "") maintenance_menu ;;
    *) usage; exit 2 ;;
esac
 "$sysctl_file" ||
                die "El ajuste SCHED_FIFO solo es temporal. Crea $sysctl_file con: kernel.sched_rt_runtime_us = -1 y aplícalo con sudo sysctl -p $sysctl_file"
            echo "CONFIG_RT_GROUP_SCHED=y; límite RT desactivado y ajuste persistente verificado."
            ;;
        "# CONFIG_RT_GROUP_SCHED is not set")
            echo "CONFIG_RT_GROUP_SCHED desactivado en el kernel; no requiere ajuste RT global."
            ;;
        *)
            die "No se pudo determinar CONFIG_RT_GROUP_SCHED en la configuración del kernel."
            ;;
    esac
}

check_health() {
    local require_build_tools="${1:-1}"
    local audit available_kb service state info stats cmd
    local -a required_commands=(dpkg timeout curl python3 systemctl sha256sum)
    if [[ "$require_build_tools" == 1 ]]; then
        required_commands+=(git make sudo find)
    else
        required_commands+=(find)
    fi
    for cmd in "${required_commands[@]}"; do
        command -v "$cmd" >/dev/null || die "Falta el comando requerido: $cmd"
    done
    audit="$(dpkg --audit 2>&1)" || die "dpkg --audit falló: $audit"
    [[ -z "$audit" ]] || die "DPKG necesita reparación antes de continuar: $audit"
    available_kb="$(df -Pk / | awk 'NR==2 {print $4}')"
    [[ "$available_kb" =~ ^[0-9]+$ ]] && (( available_kb >= 1048576 )) ||
        die "Se requiere al menos 1 GiB libre en /."
    for service in klipper klipper-mcu moonraker; do
        state="$(systemctl is-active "$service" 2>/dev/null || true)"
        [[ "$state" == active ]] || die "$service no está activo (estado: ${state:-unknown})."
    done
    info="$(curl --fail --silent --show-error --max-time 5 "$MOONRAKER/printer/info")" ||
        die "Moonraker no responde en /printer/info."
    stats="$(curl --fail --silent --show-error --max-time 5 "$MOONRAKER/printer/objects/query?print_stats=state")" ||
        die "No se pudo consultar print_stats."
    python3 -c 'import json,sys; sys.exit(0 if json.load(sys.stdin).get("result",{}).get("state")=="ready" else 1)' <<< "$info" ||
        die "Klipper no está ready."
    python3 -c 'import json,sys; s=json.load(sys.stdin).get("result",{}).get("status",{}).get("print_stats",{}).get("state"); print("Estado impresión:",s); sys.exit(0 if s in ("standby","complete","cancelled") else 1)' <<< "$stats" ||
        die "La impresora está imprimiendo, pausada o en estado ambiguo."
}

check_realtime_scheduler() {
    local output
    output="$(sudo python3 -c '
import os
import sys

policy = os.sched_getscheduler(0)
parameters = os.sched_getparam(0)
priority = os.sched_get_priority_max(os.SCHED_FIFO) // 2
try:
    os.sched_setscheduler(0, os.SCHED_FIFO, os.sched_param(priority))
except OSError as exc:
    print(f"SCHED_FIFO rechazado: errno={exc.errno}: {exc.strerror}", file=sys.stderr)
    sys.exit(1)

try:
    os.sched_setscheduler(0, policy, parameters)
except OSError as exc:
    print(f"No se pudo restaurar la política original: errno={exc.errno}: {exc.strerror}", file=sys.stderr)
    sys.exit(2)

print("SCHED_FIFO disponible a prioridad Klipper; política original restaurada.")
' 2>&1)" || die "El kernel/entorno no permite la planificación en tiempo real que necesita Klipper. Se cancela antes del backup o firmware. Detalle: $output"
    printf '%s\n' "$output"
}

get_state() {
    [[ -f "$STATE_FILE" ]] && cat "$STATE_FILE" || printf 'START'
}

manifest_value() {
    local key="$1" manifest="$2"
    [[ -s "$manifest" ]] || return 1
    awk -F= -v wanted="$key" '$1 == wanted {sub(/^[^=]*=/, ""); print; exit}' "$manifest"
}

manta_artifact_already_installed() {
    local artifact="$1" artifact_dir previous_dir current_commit previous_commit
    local current_config previous_config short_commit log_file loaded_line
    local artifact_root="$FIRMWARE_ROOT/artifacts/manta"

    [[ -L "$artifact_root/previous" ]] || return 1
    previous_dir="$(readlink -f -- "$artifact_root/previous" 2>/dev/null || true)"
    artifact_dir="$(dirname -- "$artifact")"
    [[ -n "$previous_dir" && -s "$previous_dir/manifest.txt" && -s "$artifact_dir/manifest.txt" ]] || return 1

    current_commit="$(manifest_value source_commit "$artifact_dir/manifest.txt" 2>/dev/null || true)"
    previous_commit="$(manifest_value source_commit "$previous_dir/manifest.txt" 2>/dev/null || true)"
    current_config="$(manifest_value config_sha256 "$artifact_dir/manifest.txt" 2>/dev/null || true)"
    previous_config="$(manifest_value config_sha256 "$previous_dir/manifest.txt" 2>/dev/null || true)"
    [[ -n "$current_commit" && "$current_commit" == "$previous_commit" &&
       -n "$current_config" && "$current_config" == "$previous_config" ]] || return 1

    short_commit="${current_commit:0:8}"
    log_file="$HOME_DIR/printer_data/logs/klippy.log"
    [[ -s "$log_file" ]] || return 1
    loaded_line="$(grep -E "^Loaded MCU 'mcu' .*\\(v" "$log_file" | tail -n 1 || true)"
    [[ -n "$loaded_line" && "$loaded_line" == *"$short_commit"* ]]
}

set_state() {
    local next="$1" tmp
    mkdir -p "$STATE_DIR"
    chmod 700 "$FIRMWARE_ROOT" "$STATE_DIR"
    tmp="$(mktemp "$STATE_DIR/.phase.XXXXXX")" || die "No se pudo crear el estado temporal."
    if ! printf '%s\n' "$next" > "$tmp"; then
        rm -f -- "$tmp"
        die "No se pudo escribir el estado temporal."
    fi
    chmod 600 "$tmp"
    mv -f -- "$tmp" "$STATE_FILE" || {
        rm -f -- "$tmp"
        die "No se pudo guardar la fase $next."
    }
}
ensure_profile() {
    local profile="$1" config
    if [[ "$profile" == manta ]]; then
        config="$FIRMWARE_ROOT/profiles/manta-stm32g0b1/.config"
    else
        config="$FIRMWARE_ROOT/profiles/cb1-linux/.config"
    fi
    if [[ ! -s "$config" ]]; then
        section "CONFIGURAR PERFIL $profile"
        bash "$FIRMWARE_MANAGER" --configure "$profile"
    else
        echo "Perfil $profile existente: se conserva su configuración validada."
    fi
}

prepare_manta_phase() {
    local artifact
    section "PREPARACIÓN FIRMWARE MANTA PARA DFU"
    check_health 1
    ensure_profile manta
    bash "$FIRMWARE_MANAGER" --build manta
    artifact="$(readlink -f "$FIRMWARE_ROOT/artifacts/manta/current/klipper-manta-stm32g0b1.bin")"
    [[ -s "$artifact" ]] || die "No se encuentra el artefacto Manta compilado."
    bash "$MANTA_FLASHER" --check "$artifact"
    set_state MANTA_DFU_PENDING
    echo
    echo "FIRMWARE MANTA COMPILADO Y VALIDADO."
    echo "En la siguiente ejecución se solicitará autorización para flashear por USB DFU."
    echo "No se ha detenido Klipper ni se ha escrito firmware todavía."
}

flash_manta_phase() {
    local artifact answer
    section "FLASHEO DIRECTO MANTA POR USB DFU"
    check_health 1
    artifact="$(readlink -f "$FIRMWARE_ROOT/artifacts/manta/current/klipper-manta-stm32g0b1.bin")"
    [[ -s "$artifact" ]] || die "No se encuentra el artefacto Manta compilado."
    bash "$MANTA_FLASHER" --check "$artifact"
    if manta_artifact_already_installed "$artifact"; then
        echo "La Manta ya ejecuta el mismo commit Klipper y el mismo perfil de compilación."
        echo "Se omite el flasheo DFU; no se reescribe firmware idéntico."
        set_state MANTA_VERIFIED
        return 0
    fi
    read -r -p "Escribe exactamente FLASH MANTA DFU para detener Klipper y programar la Manta: " answer
    [[ "$answer" == "FLASH MANTA DFU" ]] || die "Flasheo DFU cancelado; se conserva la fase pendiente."
    set_state MANTA_DFU_FLASHING
    bash "$MANTA_FLASHER" --flash "$artifact" ||
        die "El intento DFU no se ha podido verificar. Se conserva MANTA_DFU_FLASHING para revisión; no se continuará con el CB1."
    check_health 1
    set_state MANTA_VERIFIED
    echo
    echo "MANTA DFU COMPLETADO; Klipper vuelve a READY."
    echo "Pausa de seguridad: revisa Mainsail antes de continuar."
    echo "Cuando confirmes el estado, ejecuta de nuevo: bash scripts/update_system.sh --update"
}

install_cb1_phase() {
    local artifact
    section "FIRMWARE MCU LINUX CB1"
    check_health 1
    ensure_profile cb1
    bash "$FIRMWARE_MANAGER" --build cb1
    artifact="$(readlink -f "$FIRMWARE_ROOT/artifacts/cb1/current/klipper-mcu-cb1")"
    [[ -s "$artifact" && -x "$artifact" ]] || die "No se encuentra el ejecutable CB1 compilado."
    local artifact_hash installed_hash
    artifact_hash="$(sha256sum "$artifact" | awk '{print $1}')"
    if [[ -f "$CB1_MCU_BIN" ]]; then
        installed_hash="$(sha256sum "$CB1_MCU_BIN" | awk '{print $1}')"
    else
        installed_hash=""
    fi
    if [[ -n "$installed_hash" && "$installed_hash" == "$artifact_hash" ]]; then
        echo "La MCU Linux CB1 ya utiliza exactamente este ejecutable (SHA256 coincidente)."
        echo "Se omite la sustitución; no se reinician servicios innecesariamente."
    else
        # The installer explicitly requires EUID 0; keep the orchestrator itself unprivileged.
        sudo bash "$CB1_INSTALLER" "$artifact"
    fi
    set_state COMPLETE
    echo "ACTUALIZACIÓN DE FIRMWARE COMPLETADA. No se ha reiniciado el CB1."
    echo "Comprueba Mainsail, sensores, BLTouch y realiza las pruebas funcionales de forma supervisada."
}

run_check() {
    section "COMPROBACIÓN PREVIA — SOLO LECTURA"
    check_platform
    check_health 0
    local serial
    serial="$(find "$SERIAL_BY_ID_DIR" -maxdepth 1 -type l -name '*stm32g0b1xx*' -print -quit 2>/dev/null || true)"
    [[ -n "$serial" ]] || die "No se detecta la Manta STM32G0B1."
    printf 'Manta detectada: %s\n' "$serial"
    printf 'Fase guardada: %s\n' "$(get_state)"
    echo "COMPROBACIÓN COMPLETADA: no se han realizado cambios."
}

recover_manta_dfu() {
    local log artifact answer
    [[ "$(get_state)" == MANTA_DFU_FLASHING ]] ||
        die "La recuperación solo se admite cuando la fase guardada es MANTA_DFU_FLASHING."
    [[ "$#" -eq 1 ]] || die "Uso: --recover-manta-dfu /ruta/al/log-dfu.log"

    log="$(readlink -f -- "$1" 2>/dev/null || true)"
    [[ -n "$log" && -f "$log" && -s "$log" ]] ||
        die "No existe el log DFU indicado."
    case "$log" in
        "$FIRMWARE_ROOT"/update-logs/manta-dfu-*.log) ;;
        *) die "El log debe estar dentro de $FIRMWARE_ROOT/update-logs y tener nombre manta-dfu-*.log." ;;
    esac

    # Accept only proof that the STM32G0B1 payload was downloaded at the
    # configured 8 KiB bootloader offset. Runtime READY is checked separately.
    grep -Fq 'Downloading element to address = 0x08002000' "$log" ||
        die "El log no demuestra escritura en la dirección esperada 0x08002000."
    grep -Fq 'Download done.' "$log" ||
        die "El log no contiene la confirmación de fin de descarga DFU."
    grep -Fq 'File downloaded successfully' "$log" ||
        die "El log no confirma que dfu-util completó la descarga."

    section "RECUPERACIÓN DE ESTADO TRAS DFU"
    check_platform
    check_health 1
    artifact="$(readlink -f "$FIRMWARE_ROOT/artifacts/manta/current/klipper-manta-stm32g0b1.bin")"
    [[ -s "$artifact" ]] || die "No se encuentra el artefacto Manta validado."
    bash "$MANTA_FLASHER" --check "$artifact"

    printf 'Evidencia DFU: %s\n' "$log"
    echo "La descarga terminó y la Manta vuelve a estar comunicada; Klipper está READY."
    echo "Esta recuperación no detiene servicios ni vuelve a escribir firmware."
    read -r -p "Escribe exactamente MANTA DFU RECUPERADO para avanzar a MANTA_VERIFIED: " answer
    [[ "$answer" == "MANTA DFU RECUPERADO" ]] ||
        die "No se confirma la recuperación; la fase MANTA_DFU_FLASHING se conserva."

    set_state MANTA_VERIFIED
    echo "Fase actualizada a MANTA_VERIFIED. No se ha repetido el flasheo."
    echo "Revisa Mainsail y, cuando esté todo correcto, ejecuta: bash scripts/update_system.sh --update"
}

run_update() {
    local phase
    phase="$(get_state)"
    if [[ "$phase" == MANTA_DFU_FLASHING ]]; then
        die "Un intento DFU anterior quedó interrumpido o no se verificó. No se repetirá automáticamente. Comprueba el estado de la Manta, dfu-util y Klipper; conserva esta fase para revisión."
    fi
    check_platform
    if [[ "$phase" == COMPLETE ]]; then
        check_health 0
    else
        check_health 1
        [[ -x "$FIRMWARE_MANAGER" || -f "$FIRMWARE_MANAGER" ]] || die "Falta firmware_manager.sh."
        [[ -f "$MANTA_FLASHER" ]] || die "Falta flash_manta_dfu.sh."
        [[ -f "$CB1_INSTALLER" ]] || die "Falta install_cb1_mcu.sh."
    fi
    case "$phase" in
        START)
            section "BACKUP Y PREPARACIÓN DE FIRMWARE"
            [[ -f "$USER_BACKUP_SCRIPT" ]] || die "No se encuentra scripts/backup.sh."
            [[ -f "$BACKUP_SCRIPT" ]] || die "No se encuentra scripts/backup_system.sh."
            sudo -v
            check_realtime_scheduler
            bash "$USER_BACKUP_SCRIPT" || die "El backup de usuario falló; no se continuará."
            sudo bash "$BACKUP_SCRIPT" || die "El backup privilegiado falló; no se continuará."
            set_state FIRMWARE_PREPARED
            phase=FIRMWARE_PREPARED
            ;;
        APT_COMPLETED)
            # Backward compatibility: the previous release used this phase
            # after backup/APT. The firmware-only updater never runs APT.
            set_state FIRMWARE_PREPARED
            phase=FIRMWARE_PREPARED
            ;;
        APT_INSTALLING)
            die "El estado heredado APT_INSTALLING requiere revisar dpkg antes de actualizar firmware. No se realizará ninguna operación."
            ;;
        FIRMWARE_PREPARED)
            ;;
        MANTA_DFU_PENDING|MANTA_WAITING_FOR_MANUAL_FLASH)
            ;;
        MANTA_VERIFIED)
            ;;
        COMPLETE)
            echo "Este ciclo ya figura como COMPLETADO. No se repite."
            exit 0
            ;;
        *) die "Estado de actualización desconocido ('$phase'). No se modifica; solicita revisión." ;;
    esac

    case "$phase" in
        FIRMWARE_PREPARED) prepare_manta_phase ;;
        MANTA_DFU_PENDING|MANTA_WAITING_FOR_MANUAL_FLASH) flash_manta_phase ;;
        MANTA_VERIFIED) install_cb1_phase ;;
    esac
}

run_update_all() {
    local phase previous_phase next_phase answer

    phase="$(get_state)"
    if [[ "$phase" == COMPLETE ]]; then
        check_platform
        check_health 1
        echo "El ciclo anterior figura como COMPLETE."
        echo "Se volverán a comprobar las dos MCU y se omitirá la programación"
        echo "cuando el firmware instalado ya coincida con el artefacto esperado."
        read -r -p "Escribe exactamente INICIAR NUEVO CICLO para continuar: " answer
        [[ "$answer" == "INICIAR NUEVO CICLO" ]] ||
            { echo "Nuevo ciclo cancelado; no se ha modificado el estado."; return 0; }
        set_state START
    fi

    while true; do
        phase="$(get_state)"
        case "$phase" in
            COMPLETE)
                check_health 0
                echo
                echo "========== ACTUALIZACIÓN DE FIRMWARE COMPLETA =========="
                echo "Manta y MCU Linux CB1 han finalizado o ya estaban actualizados."
                echo "No se ha reiniciado el CB1."
                return 0
                ;;
            MANTA_VERIFIED)
                echo
                echo "La Manta está comunicando y Klipper ha vuelto a READY."
                echo "Revisa Mainsail antes de continuar con el ejecutable MCU del CB1."
                read -r -p "Escribe exactamente MANTA VERIFICADA para continuar: " answer
                [[ "$answer" == "MANTA VERIFICADA" ]] ||
                    { echo "Proceso pausado en MANTA_VERIFIED. Puedes reanudar desde el menú."; return 0; }
                ;;
            MANTA_DFU_FLASHING)
                die "El intento DFU anterior requiere verificación/recuperación explícita. No se repetirá automáticamente."
                ;;
        esac

        previous_phase="$phase"
        run_update
        next_phase="$(get_state)"
        [[ "$next_phase" != "$previous_phase" ]] ||
            die "La fase no avanzó ($phase). Se detiene para evitar un bucle; revisa la salida y el estado guardado."
    done
}

maintenance_menu() {
    local choice
    while true; do
        cat <<'MENU'

========================================================
 Ender 2 Pro — Mantenimiento de firmware Klipper
 BIGTREETECH Manta E3EZ (STM32G0B1) + CB1
========================================================
 1) ACTUALIZAR FIRMWARE — Manta STM32 + MCU Linux CB1
 2) Comprobación previa (solo lectura)
 3) Diagnóstico del sistema
 4) Estado de firmware y perfiles
 5) Ayuda paso a paso
 6) Salir

Klipper Host, Moonraker, Mainsail, Crowsnest y KlipperScreen se actualizan por
separado desde Mainsail > Update Manager. Este script programa únicamente las
dos MCU: STM32G0B1 de la Manta y MCU Linux del CB1. No ejecuta APT ni actualiza
Debian, Armbian, kernel, Device Tree o U-Boot.
MENU
        read -r -p "Selecciona una opción: " choice || return 0
        case "$choice" in
            1) run_update_all ;;
            2) run_check ;;
            3)
                [[ -f "$SCRIPT_DIR/diagnostico.sh" ]] || die "No se encuentra scripts/diagnostico.sh."
                bash "$SCRIPT_DIR/diagnostico.sh"
                ;;
            4)
                [[ -f "$FIRMWARE_MANAGER" ]] || die "No se encuentra firmware_manager.sh."
                bash "$FIRMWARE_MANAGER" --status
                ;;
            5)
                cat <<'HELP'

AYUDA RÁPIDA
1. Este actualizador solo programa la Manta STM32G0B1 y la MCU Linux del CB1.
2. No actualiza Klipper Host, Moonraker, frontends, Debian ni kernel.
3. Abre Mainsail > Update Manager para revisar esas otras actualizaciones.
4. Espera a que Mainsail indique Ready y la impresora esté inactiva.
5. En SSH: cd ~/Ender2-PRO-Klipper
6. Ejecuta: bash scripts/update_system.sh
7. Selecciona primero 2 (comprobación previa).
8. Si pasa, vuelve al menú y selecciona 1.
9. Lee cada confirmación; al concluir revisa Mainsail, sensores y movimientos de forma supervisada.

No antepongas sudo al comando completo. No apagues el CB1 durante el proceso.
Consulta docs/maintenance/actualizador.md para instrucciones completas.
HELP
                ;;
            6) echo "Saliendo del actualizador."; return 0 ;;
            *) echo "Opción no válida. Selecciona 1, 2, 3, 4, 5 o 6." >&2 ;;
        esac
    done
}

case "${1:-}" in
    --help|-h) [[ $# -eq 1 ]] || die "Argumentos adicionales no permitidos."; usage ;;
    --menu) [[ $# -eq 1 ]] || die "Argumentos adicionales no permitidos."; maintenance_menu ;;
    --check) [[ $# -eq 1 ]] || die "Argumentos adicionales no permitidos."; run_check ;;
    --check-platform) [[ $# -eq 1 ]] || die "Argumentos adicionales no permitidos."; check_platform ;;
    --update) [[ $# -eq 1 ]] || die "Argumentos adicionales no permitidos."; run_update ;;
    --update-all) [[ $# -eq 1 ]] || die "Argumentos adicionales no permitidos."; run_update_all ;;
    --recover-manta-dfu) [[ $# -eq 2 ]] || die "Uso: --recover-manta-dfu /ruta/al/log-dfu.log"; recover_manta_dfu "$2" ;;
    "") maintenance_menu ;;
    *) usage; exit 2 ;;
esac
