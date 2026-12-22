# Inventario real de hardware y software

[Inicio](../../README.md) · [Índice](../README.md) · [Arquitectura](../architecture/README.md) · [Perfiles MCU](manta-e3ez-perfiles.md)

**Estado actualizado: 22-12-2026.** Esta página describe el estado resultante del ciclo de actualización y de las comprobaciones funcionales realizadas por el propietario. El informe del 21-12-2026 se conserva como diagnóstico histórico, no como versión actual.

## 1. Hardware identificado

| Elemento | Identificación | Estado / evidencia |
|---|---|---|
| Impresora | Creality Ender 2 Pro | Modelo de esta instalación |
| Placa controladora | BIGTREETECH Manta E3EZ | Confirmada por el propietario; revisión física exacta no registrada |
| Ordenador SBC | BIGTREETECH CB1 | Confirmado por Device Tree |
| SoC del CB1 | Allwinner H616 / sun50i-h616 | Device Tree compatible |
| MCU de la Manta | STM32G0B1 | Identificador USB Klipper y perfil compilado |
| Enlace Manta–CB1 | USB serie Klipper / USB DFU | Comunicación verificada |
| MCU Linux CB1 | Proceso klipper-mcu en AArch64 | Servicio instalado y verificado |

El enlace USB se documenta sin el número de serie completo por privacidad. El sistema lo identifica por un nombre que empieza por usb-Klipper_stm32g0b1xx.

## 2. Sistema operativo y kernel

| Campo | Valor verificado |
|---|---|
| Distribución | Armbian 26.11.9 |
| Base | Debian 12 Bookworm |
| Arquitectura | arm64 / aarch64 |
| Kernel | 6.6.66-vendor-sunxi64 |
| Device Tree model | BigTreeTech CB1 |
| Compatible | bigtreetech,cb1 · allwinner,sun50i-h616 |

No se ha realizado una migración a Debian 13 Trixie. El actualizador reconoce Bookworm y Trixie, pero la instalación de esta máquina sigue en Bookworm.

## 3. Klipper y firmware después de la actualización

| Componente | Versión / configuración | Resultado |
|---|---|---|
| Klipper Host | v0.14.0-17-g9ef7a5b01 | En ejecución |
| Commit Klipper | 9ef7a5b018ce7e5c35ea1a5f25ffe332d9bf9247 | Referencia común de compilación |
| Manta MCU | STM32G0B1 · bootloader 8 KiB · cristal 8 MHz · USB PA11/PA12 | Compilada, flasheada y reenumerada |
| CB1 MCU | Linux Process · 50 MHz · USB VID 0x1d50 / PID 0x614e · serie 12345 | Compilada e instalada |
| Moonraker | API local en 127.0.0.1:7125 | READY confirmado |
| Mainsail | Interfaz operativa | Comprobada por el propietario |

Moonraker había mostrado la versión de Klipper con sufijo -dirty. La causa conocida son archivos locales antiguos de Happy Hare/MMU sin seguimiento en el árbol Klipper. El gestor tolera exclusivamente las rutas identificadas; no limpia ni elimina esos archivos. No interpretar automáticamente -dirty como una modificación de código versionado.

## 4. Servicios principales

Después de instalar ambos firmware, el instalador confirmó Klipper READY. El propietario comprobó Mainsail, sensores y funcionamiento el 22-12-2026.

| Servicio | Función | Estado confirmado en el ciclo |
|---|---|---|
| klipper.service | Klipper Host | active / READY |
| klipper-mcu.service | MCU Linux del CB1 | active |
| moonraker.service | API de Klipper | active / READY |

Servicios complementarios registrados en el diagnóstico anterior:

| Componente | Última observación disponible | Nota |
|---|---|---|
| KlipperScreen | active/enabled en el diagnóstico inicial | Volver a consultar para estado actual |
| moonraker-obico | active/enabled en el diagnóstico inicial | Volver a consultar para estado actual |
| crowsnest | failed/enabled el 21-12-2026 | Incidencia pendiente de nuevo diagnóstico |
| sonar | inactive/enabled el 21-12-2026 | Confirmar si realmente se utiliza |

Comprobar el estado real en cualquier momento:

~~~bash
systemctl is-active klipper klipper-mcu moonraker
systemctl --no-pager --full status crowsnest sonar KlipperScreen moonraker-obico
~~~

Un componente auxiliar inactivo no debe activarse a ciegas: primero hay que confirmar si la impresora dispone del hardware o función correspondiente.

## 5. Planificación de tiempo real

Configuración del kernel observada:
- CONFIG_RT_GROUP_SCHED=y.
- kernel.sched_rt_runtime_us=-1.
- Ajuste persistente en /etc/sysctl.d/10-disable-rt-group-limit.conf.
- SCHED_FIFO comprobado disponible durante la instalación del MCU Linux.

Este ajuste se conserva porque sin él klipper-mcu fallaba al establecer la planificación de tiempo real. El valor -1 elimina el límite global de ancho de banda RT y tiene un riesgo de monopolización de CPU ante una tarea RT defectuosa. Consulta [la explicación técnica](../architecture/README.md#tiempo-real-por-qué-existe-el-ajuste-rt).

## 6. Artefactos y trazabilidad del último ciclo

Los artefactos viven localmente en el CB1; no se suben al repositorio público.

| Elemento | Dato |
|---|---|
| Commit de origen | 9ef7a5b018ce7e5c35ea1a5f25ffe332d9bf9247 |
| Manta SHA256 | 24aba4e774a8fb93cd9c10520f7b558c791028655d99bcd2bcabaafbc43b59c3 |
| CB1 SHA256 | 8456e3c39b27a0606697a6b7a22d3524e7bc9bd568c440a7cb431521aa69d617 |
| Estado final del ciclo | COMPLETE |
| Resultado operativo | Klipper READY; pruebas funcionales confirmadas |

Rutas base locales:
- Perfiles: ~/klipper-firmware/profiles/
- Worktrees: ~/klipper-firmware/worktrees/
- Artefactos y manifiestos: ~/klipper-firmware/artifacts/
- Estado del ciclo: ~/klipper-firmware/update-state/phase
- Logs: ~/klipper-firmware/update-logs/

Los binarios previos y las copias de seguridad permanecen en el CB1 y deben conservarse hasta tener varias impresiones satisfactorias y copias externas verificadas.

## 7. Datos que no deben suponerse

Aún requieren inspección física o lectura de la configuración activa:
- Revisión exacta de la PCB Manta E3EZ.
- Modelo y configuración de cada driver de motor.
- Correspondencia entre conectores, pines y ejes.
- Modelo de termistores, cartucho calefactor y límites térmicos.
- Finales de carrera, sonda y sensores realmente conectados.
- Ventiladores y periféricos auxiliares.
- Recorrido, dimensiones y límites mecánicos.

No publicar el printer.cfg completo ni los directorios privados de printer_data. Para auditar la configuración se revisan localmente printer.cfg y todos sus includes, eliminando secretos antes de compartir fragmentos.
