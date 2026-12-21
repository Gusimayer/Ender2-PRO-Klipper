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
| Hostname | Omitido en la documentación pública | Dato local no necesario para el proyecto |
| Placa de impresora | BIGTREETECH Manta E3EZ | Declarada por el propietario; revisión física pendiente |
| MCU principal | STM32G0B1 | Identificador USB de Klipper |
| Enlace serie MCU | `/dev/serial/by-id/usb-Klipper_stm32g0b1xx_<identificador>-if00` | Confirmado; el número de serie se omite por privacidad |

El diagnóstico posterior leyó correctamente el modelo Device Tree: `BigTreeTech CB1`. El identificador compatible confirma `bigtreetech,cb1` y `allwinner,sun50i-h616`.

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

El `git status` mostrado no indicó modificaciones versionadas ni cambios en staging, pero sí varios archivos MMU sin seguimiento. La versión que informa Moonraker lleva el sufijo `-dirty`; conviene revisar cómo se calcula esa versión antes de interpretar el estado como una modificación de código ya versionado.

El propietario ha confirmado que anteriormente utilizaba MMU/Happy Hare, pero que ya no utiliza ese sistema en esta impresora. Por tanto, las entradas MMU sin seguimiento que aparecen a continuación se consideran restos locales de esa instalación anterior. Aun así, antes de archivarlas o eliminarlas hay que verificar que `printer.cfg` y sus includes no las carguen y conservar una copia de seguridad.\n\nEl árbol de Klipper contiene archivos locales MMU sin seguimiento:

- `klippy/extras/mmu/`
- `klippy/extras/mmu_encoder.py`
- `klippy/extras/mmu_espooler.py`
- `klippy/extras/mmu_led_effect.py`
- `klippy/extras/mmu_leds.py`
- `klippy/extras/mmu_machine.py`
- `klippy/extras/mmu_sensors.py`
- `klippy/extras/mmu_servo.py`

Moonraker reportó para Klipper `v0.13.0-699-gc707dd192-dirty`. Estos archivos deben tratarse como trabajo local que hay que preservar. No ejecutar `git pull`, `git reset`, `git clean`, rebase, cambio de rama ni reinstalación de Klipper hasta obtener una copia y determinar su procedencia y uso.

## Segunda comprobación de servicios (21-12-2026)

El diagnóstico del repositorio confirmó que los servicios principales están activos: `klipper`, `klipper-mcu`, `moonraker`, `KlipperScreen` y `moonraker-obico`. Moonraker devolvió `state: ready`.

Se detectaron dos servicios auxiliares que requieren decisión/diagnóstico:

| Servicio | Estado systemd | Interpretación pendiente |
|---|---|---|
| `crowsnest` | `failed`, habilitado | Su unidad está configurada para iniciar, pero falló en el arranque/ejecución. No asumir que sea un problema de cámara sin revisar `systemctl status` y el journal. |
| `sonar` | `inactive`, habilitado | Está habilitado para inicio, pero no se está ejecutando. Confirmar si esta impresora utiliza realmente el componente Sonar antes de activarlo. |

No se han reiniciado ni modificado estos servicios.

## Repositorios auxiliares observados

| Repositorio | Versión / commit | Estado |
|---|---|---|
| Moonraker | `v0.11.0-11-g73e8d79` / `73e8d797660c157ba5740820bef4238c5537e731` | `master` sincronizada con `origin/master`; dos archivos MMU sin seguimiento. |
| Mainsail config | `v1.2.1-1-gff3869a` / `ff3869a621db17ce3ef660adbbd3fa321995ac42` | `master` sincronizada con `origin/master`. |
| Crowsnest | `v4.2.0-1-gcf936da` / `cf936dabdcf6a3d1eb0138d8eea9044745b40db6` | `master` sincronizada con `origin/master`; servicio `failed`. |
| KlipperScreen | `v0.4.8-60-gc198419f` / `c198419fc4ee55380e9a2c1c6b5011d83feed531` | `master` sincronizada con `origin/master`; servicio activo. |

Moonraker contiene también archivos locales MMU sin seguimiento:

- `moonraker/components/mmu_server.py`
- `moonraker/components/timelapse.py`

No limpiar ni reemplazar estos archivos hasta obtener los backups y comprobar los includes activos. El propietario confirma que Happy Hare/MMU ya no se utiliza en esta impresora.

## Servicios y etiquetas heredadas

Las descripciones systemd mostradas fueron `Klipper 3D Printer Firmware SV1` y `API Server for Klipper SV1`. Esas cadenas pueden ser etiquetas heredadas de una instalación anterior y no demuestran el modelo de impresora que está configurado. No cambiarlas hasta revisar las unidades en `/etc/systemd/system/` y la configuración activa.

## Configuración de impresora observada

En `~/printer_data/config/` hay un `printer.cfg` activo, varias copias históricas y configuraciones auxiliares que mencionan ADXL, Eddy, MMU, Sonar, Obico y otras funciones. La mera presencia de estos archivos no demuestra que esos componentes estén instalados ni activos en la Ender 2 Pro.

Antes de publicar una configuración limpia se debe revisar:
1. `printer.cfg` activo y todos sus [include].
2. Modelo y revisión exactos de la Manta.
3. Motores, drivers, sensores, finales de carrera y cableado.
4. Hotend, termistores, cama y límites térmicos.
5. Dimensiones, recorrido y sentido de movimiento.
6. Sondas y periféricos realmente instalados.

No subir los archivos actuales completos al repositorio público: pueden contener identificadores, rutas personales, credenciales u otros datos privados.

## Incidencias y comprobaciones pendientes

- Diagnosticar por qué `crowsnest.service` aparece `failed`. Consultar estado extendido y journal del arranque actual; no reiniciar todavía ni asumir que haya cámara conectada.
- Confirmar si Sonar se utiliza en esta impresora; el servicio aparece `inactive` pero `enabled`.
- Determinar si los módulos MMU locales de Klipper y Moonraker pertenecen a una integración activa y qué componentes los requieren.

## Datos pendientes

- Revisión física y serigrafía de la Manta E3EZ.
- Evidencia de las opciones de compilación vigentes de STM32G0B1.
- Configuración de Klipper del modelo Ender 2 Pro, validada componente por componente.
- Identificación de la versión y método de instalación de Armbian.
- Confirmar si Crowsnest, ADXL345, Eddy, Sonar, MMU y otros periféricos están conectados a esta impresora o son restos de otra configuración.
- Confirmar la versión instalada de Moonraker desde su repositorio Git y Mainsail desde su despliegue.
