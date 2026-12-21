#!/usr/bin/env bash
#
# Menú de navegación y utilidades para Ender 2 Pro Klipper.
# Las operaciones sobre el sistema se ejecutan solo cuando el usuario las elige.
#
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

pause() {
    printf '\nPulsa Intro para volver al menú principal...'
    read -r _
}

show_doc() {
    local title="$1"
    local path="$2"
    printf '\n========== %s ==========\n\n' "$title"
    if [[ ! -f "$ROOT_DIR/$path" ]]; then
        echo "El documento todavía no está disponible: $path"
        pause
    elif command -v less >/dev/null 2>&1; then
        less -R "$ROOT_DIR/$path"
    else
        cat "$ROOT_DIR/$path"
        pause
    fi
}

confirm_action() {
    local phrase="$1"
    printf '\nPara confirmar, escribe exactamente: %s\n> ' "$phrase"
    read -r answer
    [[ "$answer" == "$phrase" ]]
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

  UTILIDADES
  12) Diagnóstico de solo lectura
  13) Crear backup privado de usuario
  14) Crear backup privilegiado de sistema

  0) Salir
========================================================
MENU
    printf 'Selecciona una opción: '
    read -r choice

    case "$choice" in
        1) show_doc "INICIO" "README.md" ;;
        2) show_doc "ÍNDICE" "docs/README.md" ;;
        3) show_doc "PLAN DE TRABAJO" "docs/PLAN.md" ;;
        4) show_doc "INVENTARIO" "docs/hardware/inventario-sistema.md" ;;
        5) show_doc "MANTA E3EZ" "docs/hardware/manta-e3ez-perfiles.md" ;;
        6) show_doc "LÍNEA BASE" "docs/installation/linea-base.md" ;;
        7) show_doc "ACTUALIZACIONES" "docs/maintenance/actualizaciones.md" ;;
        8) show_doc "PROYECTO ENDER 3 V2" "docs/maintenance/reutilizacion-ender3-v2.md" ;;
        9) show_doc "COPIAS DE SEGURIDAD" "docs/maintenance/seguridad-backups.md" ;;
        10) show_doc "CONFIGURACIÓN" "docs/configuration/README.md" ;;
        11) show_doc "RECUPERACIÓN" "docs/recovery/README.md" ;;
        12) run_diagnostic ;;
        13) run_user_backup ;;
        14) run_system_backup ;;
        0) echo "Hasta pronto."; exit 0 ;;
        *) echo "Opción no válida."; pause ;;
    esac
done
