#!/usr/bin/env bash
#
# Backup de usuario para Ender 2 Pro / BIGTREETECH CB1.
# No detiene servicios ni modifica la instalación: crea un archivo privado nuevo.
# GNU tar conserva los enlaces simbólicos en lugar de seguirlos.
#
set -Eeuo pipefail
export LC_ALL=C
umask 077

HOME_DIR="${HOME:-/home/biqu}"
BACKUP_DIR="${BACKUP_DIR:-$HOME_DIR/backups/ender2-pro}"
STAMP="$(date '+%Y%m%d-%H%M%S')-${BASHPID}"
HOST="$(hostname -s 2>/dev/null || hostname)"
ARCHIVE="$BACKUP_DIR/${HOST}-backup-$STAMP.tar.gz"
PARTIAL="$ARCHIVE.partial"
CHECKSUM="$ARCHIVE.sha256"
WORK_DIR="$(mktemp -d)"
MANIFEST="$WORK_DIR/backup-manifest.txt"

cleanup() {
    rm -rf -- "$WORK_DIR"
    if [[ -e "$PARTIAL" ]]; then
        printf 'AVISO: se conserva un archivo parcial para inspección: %s\n' "$PARTIAL" >&2
    fi
}
trap cleanup EXIT

fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

for cmd in tar gzip df sha256sum hostname date mktemp; do
    command -v "$cmd" >/dev/null 2>&1 || fail "No se encuentra el comando requerido: $cmd"
done

[[ -d "$HOME_DIR" ]] || fail "No existe HOME: $HOME_DIR"
mkdir -p -- "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"
[[ -w "$BACKUP_DIR" ]] || fail "No se puede escribir en $BACKUP_DIR"
[[ ! -e "$ARCHIVE" && ! -L "$ARCHIVE" && ! -e "$PARTIAL" && ! -L "$PARTIAL" && ! -e "$CHECKSUM" && ! -L "$CHECKSUM" ]] ||
    fail "El destino ya existe; no se sobrescribirá."

FREE_KB="$(df -Pk "$BACKUP_DIR" | awk 'NR==2 {print $4}')"
[[ "$FREE_KB" =~ ^[0-9]+$ ]] || fail "No se pudo determinar el espacio libre."
(( FREE_KB >= 524288 )) || fail "Se requieren al menos 512 MiB libres en el destino."

# Se incluyen árboles completos para conservar tanto archivos versionados como
# modificaciones locales y archivos sin seguimiento (por ejemplo módulos MMU).
CANDIDATES=(
    printer_data
    klipper
    moonraker
    mainsail-config
    mainsail
    KlipperScreen
    crowsnest
    moonraker-obico
    moonraker-timelapse
    sonar
    print_area_bed_mesh
    katapult
    kiauh
)

INCLUDE=()
MISSING=()
for item in "${CANDIDATES[@]}"; do
    if [[ -e "$HOME_DIR/$item" || -L "$HOME_DIR/$item" ]]; then
        INCLUDE+=("$item")
    else
        MISSING+=("$item")
    fi
done
(("${#INCLUDE[@]}" > 0)) || fail "No se encontró ningún directorio que respaldar."

{
    echo "Ender 2 Pro / BIGTREETECH Manta E3EZ + CB1 — backup de usuario"
    echo "Created: $(date --iso-8601=seconds)"
    echo "Hostname: $(hostname)"
    echo "User: $(id -un)"
    echo "Kernel: $(uname -a)"
    echo
    echo "Operating system:"
    cat /etc/os-release 2>/dev/null || true
    echo
    echo "Included paths (relative to HOME):"
    printf '  %s\n' "${INCLUDE[@]}"
    echo
    echo "Missing optional paths:"
    if (("${#MISSING[@]}" > 0)); then
        printf '  %s\n' "${MISSING[@]}"
    else
        echo "  none"
    fi
    echo
    echo "Git repository state:"
    for item in "${INCLUDE[@]}"; do
        if [[ -d "$HOME_DIR/$item/.git" ]]; then
            echo "--- $item ---"
            git -C "$HOME_DIR/$item" status --short --branch 2>&1 || true
            git -C "$HOME_DIR/$item" log -1 --format='commit: %H%nsubject: %s' 2>&1 || true
        fi
    done
    echo
    echo "Serial device links:"
    if [[ -d /dev/serial/by-id ]]; then
        find /dev/serial/by-id -maxdepth 1 -type l -printf '%f -> %l\n' 2>/dev/null || true
    fi
} > "$MANIFEST"

printf 'Creando backup privado: %s\n' "$ARCHIVE"
printf 'Incluyendo: %s\n' "${INCLUDE[*]}"
tar --create --gzip --file="$PARTIAL" --preserve-permissions \
    --warning=no-file-changed \
    -C "$HOME_DIR" "${INCLUDE[@]}" \
    -C "$WORK_DIR" "$(basename "$MANIFEST")" ||
    fail "tar no pudo completar el backup."

gzip -t "$PARTIAL" || fail "La verificación gzip ha fallado."
tar -tzf "$PARTIAL" >/dev/null || fail "La verificación de estructura tar ha fallado."

mv -- "$PARTIAL" "$ARCHIVE"
chmod 600 "$ARCHIVE"
HASH="$(sha256sum "$ARCHIVE" | awk '{print $1}')"
printf '%s  %s\n' "$HASH" "$(basename "$ARCHIVE")" > "$CHECKSUM"
chmod 600 "$CHECKSUM"

printf '\nBACKUP COMPLETADO Y VERIFICADO\n'
printf 'Archivo: %s\nSHA256: %s\n' "$ARCHIVE" "$HASH"
echo "El backup incluye árboles de usuario, incluidos archivos locales no versionados."
echo "No incluye una imagen completa del sistema, /etc ni un procedimiento de restauración bare-metal."
echo "Copia el archivo y su checksum fuera del CB1. No los subas al repositorio público."
