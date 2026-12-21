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
    elif command -v less >/dev/null 2>&1; then
        less -R "$ROOT_DIR/$path"
    else
        cat "$ROOT_DIR/$path"
        pause
    fi
}

run_diagnostic() {
    printf '\nSe ejecutará un diagnóstico de solo lectura.\n\n'
    bash "$ROOT_DIR/scripts/diagnostico.sh"
    pause
}

run_backup() {
    cat <<'NOTICE'
El backup incluirá datos de configuración y repositorios locales que pueden
contener credenciales, claves API, tokens o información privada.

Se guardará en ~/backups/ender2-pro/ con permisos privados.
No se subirá a GitHub.
NOTICE
    printf '\n¿Crear ahora el backup privado? Escribe CREAR para continuar: '
    read -r answer
    if [[ "$answer" == "CREAR" ]]; then
        bash "$ROOT_DIR/scripts/backup.sh"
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
  3) Inventario de hardware y sistema
  4) Línea base de software
  5) Política de actualizaciones
  6) Copias de seguridad
  7) Configuración de impresora
  8) Recuperación

  UTILIDADES
  9) Diagnóstico de solo lectura
  10) Crear backup privado de usuario

  0) Salir
========================================================
MENU
    printf 'Selecciona una opción: '
    read -r choice

    case "$choice" in
        1) show_doc "INICIO" "README.md" ;;
        2) show_doc "ÍNDICE" "docs/README.md" ;;
        3) show_doc "INVENTARIO" "docs/hardware/inventario-sistema.md" ;;
        4) show_doc "LÍNEA BASE" "docs/installation/linea-base.md" ;;
        5) show_doc "ACTUALIZACIONES" "docs/maintenance/actualizaciones.md" ;;
        6) show_doc "COPIAS DE SEGURIDAD" "docs/maintenance/seguridad-backups.md" ;;
        7) show_doc "CONFIGURACIÓN" "docs/configuration/README.md" ;;
        8) show_doc "RECUPERACIÓN" "docs/recovery/README.md" ;;
        9) run_diagnostic ;;
        10) run_backup ;;
        0) echo "Hasta pronto."; exit 0 ;;
        *) echo "Opción no válida."; pause ;;
    esac
done
