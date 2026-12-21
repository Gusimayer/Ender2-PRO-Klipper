#!/usr/bin/env bash
#
# Menú de navegación y utilidades para Ender 2 Pro Klipper.
# Las operaciones sobre el sistema se ejecutan solo cuando el usuario las elige.
#
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

DOC_TITLES=(
    "INICIO / README"
    "ÍNDICE DE DOCUMENTACIÓN"
    "PLAN DE TRABAJO"
    "INVENTARIO DE HARDWARE Y SISTEMA"
    "MANTA E3EZ — PERFILES MCU"
    "LÍNEA BASE DE SOFTWARE"
    "POLÍTICA DE ACTUALIZACIONES"
    "REUTILIZACIÓN DEL PROYECTO ENDER 3 V2"
    "COPIAS DE SEGURIDAD"
    "CONFIGURACIÓN DE IMPRESORA"
    "RECUPERACIÓN"
    "GUÍA DEL ACTUALIZADOR DE FIRMWARE"
)
DOC_PATHS=(
    "README.md"
    "docs/README.md"
    "docs/PLAN.md"
    "docs/hardware/inventario-sistema.md"
    "docs/hardware/manta-e3ez-perfiles.md"
    "docs/installation/linea-base.md"
    "docs/maintenance/actualizaciones.md"
    "docs/maintenance/reutilizacion-ender3-v2.md"
    "docs/maintenance/seguridad-backups.md"
    "docs/configuration/README.md"
    "docs/recovery/README.md"
    "docs/maintenance/actualizador.md"
)

pause() {
    printf '\nPulsa Intro para volver al menú principal...'
    read -r _
}

confirm_action() {
    local phrase="$1"
    printf '\nPara confirmar, escribe exactamente: %s\n> ' "$phrase"
    read -r answer
    [[ "$answer" == "$phrase" ]]
}

show_doc() {
    local index="$1"
    local total="${#DOC_PATHS[@]}"
    local choice path

    while (( index >= 0 && index < total )); do
        path="${DOC_PATHS[$index]}"
        printf '\n========================================================\n'
        printf '  %s  [%s/%s]\n' "${DOC_TITLES[$index]}" "$((index + 1))" "$total"
        printf '========================================================\n\n'

        if [[ -f "$ROOT_DIR/$path" ]]; then
            if command -v less >/dev/null 2>&1; then
                less -R "$ROOT_DIR/$path"
            else
                cat "$ROOT_DIR/$path"
            fi
        else
            printf 'Documento aún no disponible: %s\n' "$path"
        fi

        cat <<'NAV'
[N] Siguiente apartado    [P] Apartado anterior
[H] Home / inicio         [M] Menú principal
NAV
        printf 'Acción: '
        read -r choice
        case "${choice,,}" in
            n) if (( index + 1 < total )); then index=$((index + 1)); else echo "Ya estás en el último apartado."; pause; fi ;;
            p) if (( index > 0 )); then index=$((index - 1)); else echo "Ya estás en el primer apartado."; pause; fi ;;
            h) index=0 ;;
            m|q) return 0 ;;
            *) echo "Opción no válida."; pause ;;
        esac
    done
}

run_diagnostic() {
    printf '\nSe ejecutará un diagnóstico de solo lectura.\n\n'
    bash "$ROOT_DIR/scripts/diagnostico.sh"
    pause
}

run_user_backup() {
    cat <<'NOTICE'
El backup de usuario incluye configuraciones y repositorios locales que pueden
contener credenciales, claves API, tokens o información privada.

Se guardará en ~/backups/ender2-pro/ con permisos privados.
No se subirá a GitHub.
NOTICE
    if confirm_action "CREAR BACKUP DE USUARIO"; then
        bash "$ROOT_DIR/scripts/backup.sh"
    else
        echo "Operación cancelada; no se ha creado ningún archivo."
    fi
    pause
}

run_firmware_updater() {
    cat <<'NOTICE'
El actualizador programa exclusivamente:
- Firmware STM32G0B1 de la Manta E3EZ.
- MCU Linux del CB1.

No actualiza Debian/Armbian, kernel ni Klipper Host/Moonraker/frontends.
Las operaciones requieren impresora en reposo, backups y confirmaciones.
NOTICE
    bash "$ROOT_DIR/scripts/update_system.sh"
    pause
}

run_system_backup() {
    cat <<'NOTICE'
El backup privilegiado incluye archivos del sistema, unidades systemd,
el ejecutable MCU y configuraciones de arranque/red existentes.
El archivo puede contener secretos; se guardará en un directorio privado.
Se requieren al menos 1 GiB libres y las rutas críticas que comprueba el script.
NOTICE
    if confirm_action "CREAR BACKUP DE SISTEMA"; then
        sudo bash "$ROOT_DIR/scripts/backup_system.sh"
    else
        echo "Operación cancelada; no se ha creado ningún archivo."
    fi
    pause
}

while true; do
    cat <<'MENU'

========================================================
  CREALITY ENDER 2 PRO — KLIPPER / MANTA E3EZ + CB1
========================================================
  DOCUMENTACIÓN
  1) Inicio / README
  2) Índice de documentación
  3) Plan de trabajo
  4) Inventario de hardware y sistema
  5) Manta E3EZ — perfiles MCU de referencia
  6) Línea base de software
  7) Política de actualizaciones
  8) Reutilización del proyecto Ender 3 V2
  9) Copias de seguridad
  10) Configuración de impresora
  11) Recuperación
  12) Guía del actualizador de firmware

  UTILIDADES
  13) Diagnóstico de solo lectura
  14) Crear backup privado de usuario
  15) Crear backup privilegiado de sistema
  16) Actualizador de firmware (Manta + CB1)

  0) Salir
========================================================
MENU
    printf 'Selecciona una opción: '
    read -r choice

    case "$choice" in
        1) show_doc 0 ;;
        2) show_doc 1 ;;
        3) show_doc 2 ;;
        4) show_doc 3 ;;
        5) show_doc 4 ;;
        6) show_doc 5 ;;
        7) show_doc 6 ;;
        8) show_doc 7 ;;
        9) show_doc 8 ;;
        10) show_doc 9 ;;
        11) show_doc 10 ;;
        12) show_doc 11 ;;
        13) run_diagnostic ;;
        14) run_user_backup ;;
        15) run_system_backup ;;
        16) run_firmware_updater ;;
        0) echo "Hasta pronto."; exit 0 ;;
        *) echo "Opción no válida."; pause ;;
    esac
done
