# Política de actualizaciones

## Regla principal

No realizar actualizaciones en una impresora operativa sin copia de seguridad comprobada, revisión de cambios y plan de reversión.

## Capas independientes

1. **Sistema Armbian/Debian:** paquetes y kernel.
2. **Klipper Host:** código Python y dependencias del host.
3. **Moonraker y frontends:** Moonraker, Mainsail y KlipperScreen.
4. **Servicios auxiliares:** Obico, Crowsnest, timelapse y otros, solo si se usan.
5. **MCU de la impresora:** firmware de la Manta STM32G0B1.
6. **MCU Linux CB1:** ejecutable `klipper_mcu`, solo si se requiere y se valida.

Una actualización de una capa no autoriza a actualizar las demás.

## Bookworm

Bookworm es la plataforma de referencia real de este proyecto. `scripts/update_system.sh` admite Debian 12 Bookworm y Debian 13 Trixie, comprueba el identificador de versión y valida el CB1 ARM64 antes de cualquier operación. GitHub Actions incluye pruebas que aceptan Bookworm/Trixie y rechazan otras distribuciones.

## Trixie

Trixie se considerará una plataforma adicional y no una migración automática. Antes de declarar soporte hay que probar:
- instalación limpia de las dependencias;
- servicios systemd;
- permisos y planificación en tiempo real;
- comunicación USB con STM32G0B1;
- MCU Linux del CB1;
- periféricos conectados;
- recuperación tras reinicio y pérdida de alimentación.

## Klipper local modificado

En la captura de 21-12-2026, el repositorio Klipper estaba 148 commits detrás de upstream y contenía archivos MMU sin seguimiento. El propietario confirmó que MMU/Happy Hare ya no se utiliza en esta impresora. Está prohibido usar sobre ese árbol:
- `git pull` o `git merge`;
- `git reset --hard`;
- `git clean`;
- cambio de rama;
- reinstalación sobre el mismo directorio.

Primero se debe crear una copia completa que incluya archivos ocultos y no versionados, calcular un checksum y estudiar las dependencias MMU. La actualización debe probarse en un worktree o copia aislada.

## Firmware

No compilar ni flashear hasta confirmar revisión de placa, chip, bootloader, reloj, comunicación, offset y método de programación. El nombre del dispositivo serie no basta para decidir todas las opciones de `make menuconfig`.

Toda operación de firmware requiere:
- impresora sin impresión activa ni pausada;
- alimentación estable;
- copia de seguridad verificada;
- artefacto con manifiesto y SHA256;
- confirmación manual de la operación;
- verificación posterior de comunicación y estado READY.

## Gestor de actualizaciones

Las actualizaciones de Klipper/Moonraker/frontend se mantendrán diferenciadas de las de MCU. La interfaz Mainsail Update Manager puede utilizarse para componentes que gestione correctamente; revisar individualmente los cambios de sistema antes de aceptar actualizaciones del kernel, bootloader, Device Tree o firmware de Armbian.


## Actualizador de firmware de esta máquina

El script principal es [`scripts/update_system.sh`](../../scripts/update_system.sh). Admite Debian 12 Bookworm y Debian 13 Trixie y programa exclusivamente la MCU STM32G0B1 de la Manta y la MCU Linux del CB1. No instala paquetes APT ni actualiza Klipper Host, Moonraker, Mainsail, kernel o Armbian.

Consulta la [guía completa del actualizador](actualizador.md). El proceso exige backups, preflight, confirmaciones manuales y comprobación de READY; no es una actualización desatendida.
