# Inventario de hardware y sistema

Fecha de referencia: 21-12-2026. Fuente: información de terminal facilitada por el propietario.

## Identidad de la plataforma host

| Campo | Valor | Evidencia |
|---|---|---|
| SBC | BIGTREETECH CB1 | `/proc/device-tree/compatible` |
| Device Tree compatible | `bigtreetech,cb1` / `allwinner,sun50i-h616` | Confirmado |
| Sistema | Armbian 26.5.1 Bookworm | `/etc/os-release` |
| Base Debian | Debian GNU/Linux 12 | Confirmado |
| Kernel | `6.6.66-vendor-sunxi64` | `uname -a` |
| Arquitectura | `arm64` / `aarch64` | Confirmado |
| Hostname | `MANTA-E3EZ` | Salida del sistema |
| Placa de impresora | BIGTREETECH Manta E3EZ | Declarada por el propietario; revisión física pendiente |
| MCU principal | STM32G0B1 | Identificador USB de Klipper |
| Enlace serie MCU | `/dev/serial/by-id/usb-Klipper_stm32g0b1xx_340036001750425938323120-if00` | Confirmado en inventario |

La salida de `cat /proc/device-tree/model` llegó concatenada con el prompt del terminal y no permite registrar con seguridad el valor literal. El identificador compatible confirma el CB1.

## Estado de Klipper y servicios

| Componente | Dato observado | Estado |
|---|---|---|
| Klipper | `v0.13.0-699-gc707dd192` | En ejecución; árbol local modificado |
| Commit Klipper | `c707dd19214709dc23684b254a68e3bf69e4cfb3` | 2026-06-14 |
| Rama | `master` | 148 commits por detrás de `origin/master` |
| Moonraker | API local en puerto 7125 | En ejecución |
| Estado de impresora | `ready` | Confirmado por `/printer/info` |
| Mainsail | 2.20.0 | Identificado en el log de Moonraker |
| KlipperScreen | `v0.4.8-60-gc198419f` | Identificado en el log de Moonraker |
| Moonraker Obico | Servicio activo | Confirmado |
| MCU Linux | `klipper-mcu.service` activo | Confirmado |

El `git status` mostrado no indicó modificaciones versionadas ni cambios en staging, pero sí varios archivos MMU sin seguimiento. La versión que informa Moonraker lleva el sufijo `-dirty`; conviene revisar cómo se calcula esa versión antes de interpretar el estado como una modificación de código ya versionado.\n\nEl árbol de Klipper contiene archivos locales MMU sin seguimiento:

- `klippy/extras/mmu/`
- `klippy/extras/mmu_encoder.py`
- `klippy/extras/mmu_espooler.py`
- `klippy/extras/mmu_led_effect.py`
- `klippy/extras/mmu_leds.py`
- `klippy/extras/mmu_machine.py`
- `klippy/extras/mmu_sensors.py`
- `klippy/extras/mmu_servo.py`

Moonraker reportó `v0.13.0-699-gc707dd192-dirty`. Estos archivos deben tratarse como trabajo local que hay que preservar. No ejecutar `git pull`, `git reset`, `git clean`, rebase, cambio de rama ni reinstalación de Klipper hasta obtener una copia y determinar su procedencia y uso.

## Servicios y etiquetas heredadas\n\nLas descripciones systemd mostradas fueron `Klipper 3D Printer Firmware SV1` y `API Server for Klipper SV1`. Esas cadenas pueden ser etiquetas heredadas de una instalación anterior y no demuestran el modelo de impresora que está configurado. No cambiarlas hasta revisar las unidades en `/etc/systemd/system/` y la configuración activa.\n\nServicios que aparecieron activos en la consulta facilitada: `klipper-mcu`, `klipper`, `KlipperScreen`, `moonraker-obico` y `moonraker`. Crowsnest y Sonar no aparecieron en esa lista de servicios activos.\n\n## Configuración de impresora observada

En `~/printer_data/config/` hay un `printer.cfg` activo, varias copias históricas y configuraciones auxiliares que mencionan ADXL, Eddy, MMU, Sonar, Obico y otras funciones. La mera presencia de estos archivos no demuestra que esos componentes estén instalados ni activos en la Ender 2 Pro.

Antes de publicar una configuración limpia se debe revisar:
1. `printer.cfg` activo y todos sus [include].
2. Modelo y revisión exactos de la Manta.
3. Motores, drivers, sensores, finales de carrera y cableado.
4. Hotend, termistores, cama y límites térmicos.
5. Dimensiones, recorrido y sentido de movimiento.
6. Sondas y periféricos realmente instalados.

No subir los archivos actuales completos al repositorio público: pueden contener identificadores, rutas personales, credenciales u otros datos privados.

## Datos pendientes

- Revisión física y serigrafía de la Manta E3EZ.
- Evidencia de las opciones de compilación vigentes de STM32G0B1.
- Configuración de Klipper del modelo Ender 2 Pro, validada componente por componente.
- Identificación de la versión y método de instalación de Armbian.
- Confirmar si Crowsnest, ADXL345, Eddy, Sonar, MMU y otros periféricos están conectados a esta impresora o son restos de otra configuración.
- Confirmar la versión instalada de Moonraker desde su repositorio Git y Mainsail desde su despliegue.
