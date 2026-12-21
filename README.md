# Creality Ender 2 Pro — Klipper sobre BIGTREETECH Manta E3EZ + CB1

Documentación y herramientas de mantenimiento para una Creality Ender 2 Pro con BIGTREETECH Manta E3EZ y BIGTREETECH CB1.

> **Estado del proyecto (21-12-2026):** fase de inventario y preparación documental. El sistema comunicado utiliza Armbian 26.5.1 sobre Debian 12 Bookworm, kernel 6.6.66-vendor-sunxi64 y arquitectura ARM64. Klipper está en ejecución y Moonraker informa `ready`. La identificación exacta de la revisión de placa, el perfil de compilación de ambas MCU y la configuración mecánica/electrónica de la Ender 2 Pro aún deben validarse antes de habilitar operaciones de firmware.

## Objetivo

Crear una instalación reproducible, mantenible y documentada, aprovechando los procedimientos ya probados en el proyecto Ender 3 V2 / Manta E3EZ + CB1, sin copiar configuraciones de máquina que no estén verificadas para la Ender 2 Pro.

## Hardware de referencia

| Elemento | Información | Estado |
|---|---|---|
| Impresora | Creality Ender 2 Pro | Modelo objetivo; configuración pendiente de inspección |
| Placa | BIGTREETECH Manta E3EZ | Declarada por el propietario; revisión física pendiente |
| SBC | BIGTREETECH CB1 | Confirmado por Device Tree |
| MCU principal | STM32G0B1 | Identificada por el enlace USB Klipper |
| Sistema | Armbian 26.5.1 / Debian 12 Bookworm | Confirmado |
| Kernel | 6.6.66-vendor-sunxi64 | Confirmado |
| Arquitectura | arm64 | Confirmada |

La cadena USB observada fue `usb-Klipper_stm32g0b1xx_<identificador>-if00`. Esto identifica el tipo de MCU anunciado por Klipper, pero no demuestra por sí solo todos los parámetros de compilación (bootloader, reloj, interfaz y offsets).

## Software observado

- Klipper: `v0.13.0-699-gc707dd192`.
- Commit local: `c707dd19214709dc23684b254a68e3bf69e4cfb3`, fechado 2026-06-14.
- El repositorio `~/klipper` estaba en `master`, 148 commits por detrás de `origin/master` cuando se tomó el inventario.
- Hay archivos MMU sin seguimiento en `~/klipper/klippy/extras/`; Moonraker informa `v0.13.0-699-gc707dd192-dirty`.
- Klipper y Moonraker estaban activos; Moonraker devolvió `state: ready`.
- Mainsail 2.20.0 y KlipperScreen `v0.4.8-60-gc198419f` fueron identificados en el log de Moonraker.
- También se observó `moonraker-obico.service` activo.

**No se ha actualizado ni modificado el Klipper instalado.** Los archivos MMU locales deben preservarse e identificarse antes de cualquier operación Git. No ejecutar `git pull`, `git reset`, `git clean`, actualización de firmware ni migración de sistema como parte de este inventario.

## Sistema operativo y estrategia de versiones

La plataforma inicial admitida por este proyecto es **Debian 12 Bookworm sobre Armbian**, correspondiente a la instalación existente. El proyecto se diseñará para poder incorporar Debian 13 Trixie como plataforma validada independiente.

- No se fuerza la migración Bookworm → Trixie.
- No se sustituye el kernel vendor de Armbian por el kernel genérico de Debian.
- Las actualizaciones del sistema operativo se mantienen separadas de las actualizaciones de Klipper y del firmware MCU.
- La compatibilidad con Trixie solo se declarará después de probar instalación, servicios, acceso a MCU, planificación en tiempo real y periféricos en CB1.

## Primeros pasos

1. Lee [el inventario del sistema](docs/hardware/inventario-sistema.md).
2. Revisa [la línea base de software](docs/installation/linea-base.md).
3. Consulta [la política de actualizaciones](docs/maintenance/actualizaciones.md).
4. Consulta el [plan de trabajo](docs/PLAN.md).
5. Ejecuta el diagnóstico de solo lectura:

   ```bash
   cd ~/Ender2-PRO-Klipper
   bash scripts/diagnostico.sh
   ```

El diagnóstico no instala paquetes, no descarga código, no reinicia servicios, no modifica archivos y no flashea firmware.

El actualizador de firmware puede abrirse desde el menú (opción 15) o directamente:

```bash
bash scripts/update_system.sh --check-platform
bash scripts/update_system.sh --check
bash scripts/update_system.sh
```

Actualiza únicamente las MCU Manta STM32G0B1 y CB1; no actualiza Debian, kernel ni Klipper Host. Consulta la [guía del actualizador](docs/maintenance/actualizador.md).

Para abrir el menú interactivo de documentación y utilidades:

```bash
cd ~/Ender2-PRO-Klipper
bash scripts/menu.sh
```

Para crear un backup privado de los árboles de usuario (incluye archivos MMU locales sin seguimiento):

```bash
bash scripts/backup.sh
```

El backup puede contener credenciales y datos privados. Se guarda localmente con permisos restringidos; cópialo fuera del CB1 y no lo subas a GitHub.

Antes de cambios de firmware o sistema, crea también el backup privilegiado:

```bash
sudo bash scripts/backup_system.sh
```

Este segundo script requiere espacio libre suficiente y comprueba rutas críticas antes de crear el archivo.

## Estructura

- `docs/hardware/`: hardware e inventario.
- `docs/installation/`: sistema operativo y línea base de software.
- `docs/configuration/`: validación de configuración de la impresora.
- [Plan de trabajo](docs/PLAN.md): fases y estado real de validación.
- `docs/maintenance/`: actualizaciones, firmware y copias de seguridad.
- `docs/recovery/`: recuperación documentada.
- `scripts/`: herramientas de diagnóstico no destructivas.

## Principios de seguridad

1. Preservar el Klipper instalado y cualquier archivo local no versionado.
2. No copiar `printer.cfg`, macros, pines, offsets ni límites de movimiento desde otra impresora sin validarlos.
3. No compilar ni flashear firmware hasta verificar físicamente la revisión de placa y las opciones de `make menuconfig`.
4. Crear y verificar una copia de seguridad antes de cualquier cambio.
5. No incluir en el repositorio credenciales, API keys, direcciones públicas, datos de red, logs privados ni copias completas de configuración.
6. Diferenciar claramente entre datos confirmados, declarados y pendientes.

Consulta [CHANGELOG.md](CHANGELOG.md) para el historial.
