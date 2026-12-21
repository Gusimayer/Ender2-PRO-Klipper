#!/usr/bin/env bash
#
# Regression tests for update_system.sh platform detection.
# These tests do not touch the live CB1 and are intended for GitHub Actions.
#
set -Eeuo pipefail
export LC_ALL=C

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
UPDATER="$SCRIPT_DIR/../scripts/update_system.sh"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT

mkdir -p "$TMP/serial"
ln -s /dev/null "$TMP/serial/usb-Klipper_stm32g0b1xx-test-if00"
printf 'BigTreeTech CB1\0' > "$TMP/device-model"
printf 'bigtreetech,cb1\0allwinner,sun50i-h616\0' > "$TMP/device-compatible"

run_case() {
    local codename="$1" version="$2" expected="$3" os_file="$TMP/os-release"
    cat > "$os_file" <<EOF
ID=debian
PRETTY_NAME="Armbian test $codename"
VERSION_ID="$version"
VERSION_CODENAME=$codename
EOF

    local output rc=0
    output="$(env \
        CI=true \
        UPDATE_SYSTEM_TEST_MODE=1 \
        UPDATE_SYSTEM_OS_RELEASE_FILE="$os_file" \
        UPDATE_SYSTEM_DEVICE_TREE_MODEL_FILE="$TMP/device-model" \
        UPDATE_SYSTEM_DEVICE_TREE_COMPATIBLE_FILE="$TMP/device-compatible" \
        UPDATE_SYSTEM_SERIAL_DIR="$TMP/serial" \
        UPDATE_SYSTEM_BACKUP_SCRIPT="$TMP/mock-system-backup.sh" \
        UPDATE_SYSTEM_USER_BACKUP_SCRIPT="$TMP/mock-user-backup.sh" \
        UPDATE_SYSTEM_FIRMWARE_MANAGER="$TMP/mock-firmware-manager.sh" \
        UPDATE_SYSTEM_MANTA_FLASHER="$TMP/mock-manta-flasher.sh" \
        UPDATE_SYSTEM_CB1_INSTALLER="$TMP/mock-cb1-installer.sh" \
        UPDATE_SYSTEM_MOONRAKER="http://127.0.0.1:7125" \
        UPDATE_SYSTEM_ARCHITECTURE=arm64 \
        bash "$UPDATER" --check-platform 2>&1)" || rc=$?

    if [[ "$expected" == accepted ]]; then
        if (( rc != 0 )); then
            printf 'FAIL: %s debería estar admitido.\n%s\n' "$codename" "$output" >&2
            return 1
        fi
        grep -Fq "Distribución admitida por el actualizador" <<< "$output" ||
            { printf 'FAIL: falta confirmación de plataforma para %s.\n' "$codename" >&2; return 1; }
        printf 'PASS: Debian %s aceptado.\n' "$codename"
    else
        if (( rc == 0 )); then
            printf 'FAIL: %s no debería estar admitido.\n' "$codename" >&2
            return 1
        fi
        grep -Fq "Distribución no admitida" <<< "$output" ||
            { printf 'FAIL: rechazo inesperado para %s.\n%s\n' "$codename" "$output" >&2; return 1; }
        printf 'PASS: Debian %s rechazado.\n' "$codename"
    fi
}

run_case bookworm 12 accepted
run_case trixie 13 accepted
run_case bullseye 11 rejected
echo "Todas las pruebas de detección de plataforma han terminado correctamente."
