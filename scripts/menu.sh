#!/usr/bin/env bash
#
# Menú de navegación y utilidades para Ender 2 Pro Klipper.
# Permite abrir cualquier documento por número y saltar entre índice e inicio.
#
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

DOC_TITLES=(
    "GUÍA PRINCIPAL"
    "ÍNDICE DE DOCUMENTACIÓN"
    "RUTA DE APRENDIZAJE — DESDE CERO"
    "GLOSARIO TÉCNICO"
    "ARQUITECTURA: CÓMO FUNCIONA LA MÁQUINA"
    "INVENTARIO DE HARDWARE Y SOFTWARE"
    "PERFILES MCU — MANTA E3EZ + CB1"
    "LÍNEA BASE DE SOFTWARE"
    "CONFIGURACIÓN DE LA IMPRESORA"
    "ACTUALIZACIÓN MANUAL DESDE MAINSAIL"
    "POLÍTICA DE ACTUALIZACIONES"
    "ACTUALIZADOR SUPERVISADO DE FIRMWARE"
    "COPIAS DE SEGURIDAD"
    "DIAGNÓSTICO HISTÓRICO"
    "RECUPERACIÓN"
    "PLAN DE TRABAJO"
)
DOC_PATHS=(
    "README.md"
    "docs/README.md"
    "docs/aprendizaje/README.md"
    "docs/aprendizaje/glosario.md"
    "docs/architecture/README.md"
    "docs/hardware/inventario-sistema.md"
    "docs/hardware/manta-e3ez-perfiles.md"
    "docs/installation/linea-base.md"
    "docs/configuration/README.md"
    "docs/maintenance/actualizacion-manual.md"
    "docs/maintenance/actualizaciones.md"
    "docs/maintenance/actualizador.md"
    "docs/maintenance/seguridad-backups.md"
    "docs/diagnosticos/2026-12-21.md"
    "docs/recovery/README.md"
    "docs/PLAN.md"
)

pause() {
    printf '\nPulsa Intro para volver al menú principal...'
    read -r _ || true
}

confirm_action() {
    local phrase="$1" answer
    printf '\nPara confirmar, escribe exactamente: %s\n> ' "$phrase"
    read -r answer
    [[ "$answer" == "$phrase" ]]
}

show_doc() {
    local index="$1"
    local total="${#DOC_PATHS[@]}"
    local choice target path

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
            printf 'Documento no disponible: %s\n' "$path"
        fi

        cat <<'NAV'
[N] Siguiente   [P] Anterior   [I] Índice general
[H] Inicio      [J] Saltar a un número   [M] Menú principal
También puedes escribir directamente el número del documento.
NAV
        printf 'Acción: '
        read -r choice || return 0
        case "${choice,,}" in
            n)
                if (( index + 1 < total )); then index=$((index + 1)); else echo "Ya estás en el último documento."; pause; fi
                ;;
            p)
                if (( index > 0 )); then index=$((index - 1)); else echo "Ya estás en el primer documento."; pause; fi
                ;;
            i) index=1 ;;
            h) index=0 ;;
            j)
                printf 'Número del documento (1-%s): ' "$total"
                read -r target || return 0
                if [[ "$target" =~ ^[0-9]+$ ]] && (( target >= 1 && target <= total )); then
                    index=$((target - 1))
                else
                    echo "Número fuera de rango."
                    pause
                fi
                ;;
            m|q) return 0 ;;
            *)
                if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= total )); then
                    index=$((choice - 1))
                else
                    echo "Opción no válida."
                    pause
                fi
                ;;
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
Consulta primero la documentación de actualización si es la primera vez.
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
  CONOCE LA MÁQUINA
  1) Guía principal
  2) Índice de documentación
  3) Ruta de aprendizaje — desde cero
  4) Glosario técnico
  5) Arquitectura: cómo funciona la máquina
  6) Inventario de hardware y software
  7) Perfiles MCU — Manta E3EZ + CB1
  8) Línea base de software
  9) Configuración de la impresora

  MANTENIMIENTO Y ACTUALIZACIONES
  10) Actualización manual desde Mainsail
  11) Política de actualizaciones
  12) Actualizador supervisado de firmware

  COPIAS, DIAGNÓSTICO Y RECUPERACIÓN
  13) Copias de seguridad
  14) Diagnóstico histórico
  15) Recuperación
  16) Plan de trabajo

  UTILIDADES
  17) Diagnóstico de solo lectura
  18) Crear backup privado de usuario
  19) Crear backup privilegiado de sistema
  20) Actualizador de firmware (Manta + CB1)

  0) Salir
========================================================
MENU
    printf 'Selecciona una opción: '
    read -r choice || exit 0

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
        13) show_doc 12 ;;
        14) show_doc 13 ;;
        15) show_doc 14 ;;
        16) show_doc 15 ;;
        17) run_diagnostic ;;
        18) run_user_backup ;;
        19) run_system_backup ;;
        20) run_firmware_updater ;;
        0) echo "Hasta pronto."; exit 0 ;;
        *) echo "Opción no válida."; pause ;;
    esac
done
