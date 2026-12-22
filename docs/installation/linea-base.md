# Línea base actual de software

[Inicio](../../README.md) · [Índice](../README.md) · [Arquitectura](../architecture/README.md) · [Inventario](../hardware/inventario-sistema.md)

**Corte de referencia: 22-12-2026**, después de completar la actualización de las dos MCU.

## Sistema operativo y plataforma

| Elemento | Valor |
|---|---|
| SBC | BIGTREETECH CB1 |
| Sistema | Armbian 26.11.9 Bookworm |
| Base Debian | Debian GNU/Linux 12 |
| Kernel | 6.6.66-vendor-sunxi64 |
| Arquitectura | arm64 |
| Device Tree | BigTreeTech CB1 |
| MCU de la Manta | STM32G0B1 |
| Placa | BIGTREETECH Manta E3EZ |

La máquina permanece en Bookworm. Aunque el actualizador de firmware admite Bookworm y Trixie, no ejecuta una migración del sistema operativo.

## Klipper Host y MCU

| Componente | Versión / commit | Estado |
|---|---|---|
| Klipper Host | v0.14.0-17-g9ef7a5b01 | READY |
| Commit Host | 9ef7a5b018ce7e5c35ea1a5f25ffe332d9bf9247 | Base de los dos firmware |
| Manta STM32G0B1 | Compilado desde el mismo commit | Flasheado y verificado |
| MCU Linux CB1 | Compilado desde el mismo commit | Instalado y verificado |
| Moonraker | API local 127.0.0.1:7125 | READY |
| Mainsail | Interfaz web | Operativa en las comprobaciones finales |

La versión comunicada por Moonraker puede incluir el sufijo -dirty debido a los módulos Happy Hare/MMU sin seguimiento que permanecen en el árbol local de Klipper. El gestor solo tolera las rutas MMU conocidas; no ejecuta git clean ni borra esos archivos.

## Servicios

Los servicios principales klipper, klipper-mcu y moonraker quedaron activos después de la actualización y el propietario comprobó que la impresora funciona correctamente.

Un diagnóstico anterior (21-12-2026) también registró KlipperScreen y moonraker-obico activos; Crowsnest en failed y Sonar inactivo. Esas observaciones son históricas y deben comprobarse de nuevo antes de decidir si se necesitan o reparan.

## Planificación en tiempo real

El kernel informa CONFIG_RT_GROUP_SCHED=y. Para que el proceso klipper-mcu pueda usar SCHED_FIFO, se confirmó:
- kernel.sched_rt_runtime_us = -1 como valor efectivo.
- Persistencia mediante /etc/sysctl.d/10-disable-rt-group-limit.conf.
- Prueba de SCHED_FIFO disponible.

El ajuste evita el error Operation not permitted observado al iniciar klipper-mcu. Tiene una implicación importante: el límite global de tiempo RT queda desactivado y una tarea RT defectuosa podría monopolizar CPU. Está documentado en [arquitectura](../architecture/README.md#tiempo-real-por-qué-existe-el-ajuste-rt).

## Capas que se actualizan por separado

1. Armbian/Debian y kernel.
2. Klipper Host.
3. Moonraker.
4. Mainsail, KlipperScreen y servicios auxiliares.
5. Firmware STM32G0B1 de la Manta.
6. MCU Linux del CB1.

El actualizador de este repositorio solo gestiona las dos últimas. Consulta [actualización manual](../maintenance/actualizacion-manual.md) y [actualizador de firmware](../maintenance/actualizador.md).

## Comprobaciones de lectura

~~~bash
cat /etc/os-release
uname -r
dpkg --print-architecture
git -C ~/klipper describe --always --tags
git -C ~/klipper rev-parse HEAD
git -C ~/klipper status --short --branch
systemctl is-active klipper klipper-mcu moonraker
curl -s http://127.0.0.1:7125/printer/info
~~~

Las versiones de Moonraker, Mainsail y servicios auxiliares deben obtenerse de la propia instalación; no se publican aquí números que no se hayan vuelto a verificar.
