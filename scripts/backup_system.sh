#!/usr/bin/env bash
#
# Backup privilegiado de recuperación para Ender 2 Pro / Manta E3EZ / CB1.
# Debe ejecutarse con sudo; crea un archivo privado y no detiene servicios.
#
set -Eeuo pipefail
export LC_ALL=C
umask 077

fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[[ "$EUID" -eq 0 ]] || fail "Ejecuta mediante sudo: sudo bash scripts/backup_system.sh"
command -v tar >/dev/null || fail "tar no disponible."
command -v gzip >/dev/null || fail "gzip no disponible."
command -v sha256sum >/dev/null || fail "sha256sum no disponible."
command -v getent >/dev/null || fail "getent no disponible."
command -v dpkg-query >/dev/null || fail "dpkg-query no disponible."

BACKUP_USER="${SUDO_USER:-}"
[[ -n "$BACKUP_USER" && "$BACKUP_USER" != root ]] || fail "No se pudo identificar al usuario que invocó sudo."
BACKUP_HOME="$(getent passwd "$BACKUP_USER" | cut -d: -f6)"
[[ -n "$BACKUP_HOME" && -d "$BACKUP_HOME" ]] || fail "No se encontró el HOME de $BACKUP_USER."

STAMP="$(date '+%Y%m%d-%H%M%S')-${BASHPID}"
DEST_DIR="$BACKUP_HOME/backups/ender2-pro/system"
ARCHIVE="$DEST_DIR/$(hostname -s)-system-backup-$STAMP.tar.gz"
PARTIAL="$ARCHIVE.partial"
CHECKSUM="$ARCHIVE.sha256"
MANIFEST="$(mktemp)"
PATHS_FILE="$(mktemp)"
MANIFEST_COPY="$DEST_DIR/backup-manifest-$STAMP.txt"

cleanup() {
    rm -f -- "$MANIFEST" "$PATHS_FILE" "$MANIFEST_COPY"
    if [[ -e "$PARTIAL" ]]; then
        printf 'AVISO: archivo parcial conservado para inspección: %s\n' "$PARTIAL" >&2
    fi
}
trap cleanup EXIT

mkdir -p -- "$DEST_DIR"
chown "$BACKUP_USER":"$(id -gn "$BACKUP_USER")" "$DEST_DIR"
chmod 700 "$DEST_DIR"
[[ ! -e "$ARCHIVE" && ! -L "$ARCHIVE" && ! -e "$PARTIAL" && ! -L "$PARTIAL" ]] || fail "El destino del archivo ya existe."
[[ ! -e "$CHECKSUM" && ! -L "$CHECKSUM" && ! -e "$MANIFEST_COPY" && ! -L "$MANIFEST_COPY" ]] || fail "El destino del checksum/manifiesto ya existe."

FREE_KB="$(df -Pk "$DEST_DIR" | awk 'NR==2 {print $4}')"
[[ "$FREE_KB" =~ ^[0-9]+$ ]] && (( FREE_KB >= 1048576 )) || fail "Se requiere al menos 1 GiB libre en el destino."

# Rutas críticas: no declarar un backup de sistema completo si falta alguna.
REQUIRED=(
    "$BACKUP_HOME/printer_data"
    "$BACKUP_HOME/klipper"
    /usr/local/bin/klipper_mcu
    /etc/systemd/system/klipper-mcu.service
    /etc/systemd/system/klipper.service
    /etc/systemd/system/moonraker.service
    /etc/os-release
    /etc/fstab
    /etc/hostname
    /etc/hosts
)
for path in "${REQUIRED[@]}"; do
    [[ -e "$path" || -L "$path" ]] || fail "Falta una ruta crítica requerida: $path"
done

OPTIONAL=(
    "$BACKUP_HOME/moonraker"
    "$BACKUP_HOME/mainsail"
    "$BACKUP_HOME/mainsail-config"
    "$BACKUP_HOME/crowsnest"
    "$BACKUP_HOME/KlipperScreen"
    "$BACKUP_HOME/moonraker-obico"
    "$BACKUP_HOME/moonraker-timelapse"
    "$BACKUP_HOME/sonar"
    "$BACKUP_HOME/print_area_bed_mesh"
    /etc/systemd/system
    /etc/NetworkManager
    /etc/netplan
    /etc/udev/rules.d
    /etc/default
    /etc/armbian
    /boot
)
: > "$PATHS_FILE"
for path in "${REQUIRED[@]}" "${OPTIONAL[@]}"; do
    if [[ -e "$path" || -L "$path" ]]; then
        relative="${path#/}"
        grep -Fqx -- "$relative" "$PATHS_FILE" || printf '%s\n' "$relative" >> "$PATHS_FILE"
    fi
done

{
    echo "Ender 2 Pro / BIGTREETECH Manta E3EZ + CB1 — backup privilegiado"
    echo "Created: $(date --iso-8601=seconds)"
    echo "Hostname: $(hostname)"
    echo "Invoking user: $BACKUP_USER"
    echo "Kernel: $(uname -a)"
    echo
    echo "Included paths relative to /:"
    cat "$PATHS_FILE"
    echo
    echo "Package inventory:"
    dpkg-query -W -f='${binary:Package}\t${Version}\n' 2>/dev/null || true
    echo
    echo "MCU executable SHA256:"
    sha256sum /usr/local/bin/klipper_mcu
    echo
    echo "Git repository status:"
    for path in "$BACKUP_HOME/klipper" "$BACKUP_HOME/moonraker" "$BACKUP_HOME/mainsail-config"; do
        if [[ -d "$path/.git" ]]; then
            echo "--- $path ---"
            git -C "$path" status --short --branch 2>&1 || true
            git -C "$path" log -1 --format='%H %s' 2>&1 || true
        fi
    done
} > "$MANIFEST"

cp -- "$MANIFEST" "$MANIFEST_COPY"
chmod 600 "$MANIFEST_COPY"
mapfile -t PATHS < "$PATHS_FILE"

printf 'Creando backup privilegiado: %s\n' "$ARCHIVE"
tar --create --gzip --file="$PARTIAL" --numeric-owner --acls --xattrs \
    --warning=no-file-changed -C / "${PATHS[@]}" \
    -C "$DEST_DIR" "$(basename "$MANIFEST_COPY")" ||
    fail "tar no pudo completar el backup."

gzip -t "$PARTIAL" || fail "La verificación gzip ha fallado."
tar -tzf "$PARTIAL" >/dev/null || fail "La verificación de estructura tar ha fallado."

mv -- "$PARTIAL" "$ARCHIVE"
chown "$BACKUP_USER":"$(id -gn "$BACKUP_USER")" "$ARCHIVE"
chmod 600 "$ARCHIVE"
HASH="$(sha256sum "$ARCHIVE" | awk '{print $1}')"
printf '%s  %s\n' "$HASH" "$(basename "$ARCHIVE")" > "$CHECKSUM"
chown "$BACKUP_USER":"$(id -gn "$BACKUP_USER")" "$CHECKSUM"
chmod 600 "$CHECKSUM"

printf '\nBACKUP PRIVILEGIADO COMPLETADO Y VERIFICADO\n'
printf 'Archivo: %s\nSHA256: %s\n' "$ARCHIVE" "$HASH"
echo "La integridad se ha comprobado; todavía no equivale a una prueba de restauración."
echo "Copia el archivo y su checksum fuera del CB1. No los subas al repositorio público."
