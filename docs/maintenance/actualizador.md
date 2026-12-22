# Actualizador supervisado de firmware — Manta E3EZ + CB1

[Inicio](../../README.md) · [Índice](../README.md) · [Perfiles MCU](../hardware/manta-e3ez-perfiles.md) · [Guía manual](actualizacion-manual.md) · [Backups](seguridad-backups.md) · [Recuperación](../recovery/README.md)

## 1. Qué hace y qué no hace

El actualizador principal es scripts/update_system.sh. Compila y actualiza exclusivamente:

1. La MCU STM32G0B1 de la Manta E3EZ mediante USB DFU.
2. La MCU Linux del CB1, sustituyendo de forma transaccional /usr/local/bin/klipper_mcu.

No actualiza Klipper Host, Moonraker, Mainsail, KlipperScreen, Crowsnest, Obico, Armbian, Debian, paquetes APT, kernel, Device Tree ni U-Boot. Las aplicaciones se actualizan desde Mainsail Update Manager; el sistema operativo se mantiene por separado.

Admite Debian 12 Bookworm y Debian 13 Trixie en CB1 ARM64. Esta máquina funciona actualmente con Armbian 26.11.9 / Bookworm.

## 2. Cómo protege la instalación

Antes de programar firmware, el proceso:
- Comprueba CB1, arquitectura, distribución y presencia única de la MCU STM32G0B1.
- Exige klipper, klipper-mcu y moonraker activos, Moonraker READY e impresora inactiva.
- Verifica espacio libre, estado de dpkg y el requisito SCHED_FIFO.
- Crea un backup de usuario y un backup privilegiado de sistema.
- Compila en worktrees aislados basados en el commit exacto de Klipper Host.
- Migra el perfil con make olddefconfig y valida las opciones críticas.
- Archiva cada artefacto con manifiesto y SHA256.
- Solicita confirmaciones textuales antes de escribir.
- Comprueba la recuperación de Klipper y conserva el rollback del ejecutable CB1.

El script se ejecuta como usuario normal, no antepongas sudo al comando completo. Solo los pasos privilegiados internos usan sudo.

## 3. Flujo de actualización

~~~text
START
  │
  ├─ backups de usuario y sistema + preflight
  ▼
FIRMWARE_PREPARED
  │
  ├─ compilar y validar Manta
  ▼
MANTA_DFU_PENDING
  │
  ├─ confirmación FLASH MANTA DFU
  ├─ detener Klipper temporalmente
  ├─ programar STM32G0B1 por USB DFU
  └─ reconexión USB + Moonraker READY
  ▼
MANTA_VERIFIED
  │
  ├─ pausa para revisar Mainsail
  ├─ compilar CB1 Linux MCU
  ├─ conservar binario anterior y SHA256
  ├─ confirmación INSTALAR CB1 MCU
  └─ instalar y verificar READY
  ▼
COMPLETE
~~~

Las fases se guardan en ~/klipper-firmware/update-state/phase. No edites ni borres ese archivo para intentar saltarte una etapa. Si una fase falla, conserva la salida y el log antes de repetir operaciones.

## 4. Uso desde el menú

~~~bash
cd ~/Ender2-PRO-Klipper
bash scripts/menu.sh
~~~

Selecciona el apartado de actualización de firmware. El actualizador abre su propio menú:
1. Primero ejecuta la comprobación previa (opción 2).
2. Si pasa, vuelve al menú y elige actualizar firmware (opción 1).
3. Lee cada confirmación y no dejes la impresora sin supervisión.
4. Cuando la Manta vuelva a READY, revisa Mainsail antes de continuar con el CB1.

## 5. Uso por terminal

Comprobaciones de solo lectura:

~~~bash
cd ~/Ender2-PRO-Klipper
bash scripts/update_system.sh --check-platform
bash scripts/update_system.sh --check
~~~

Ciclo completo supervisado, con confirmaciones:

~~~bash
bash scripts/update_system.sh --update-all
~~~

Avance controlado por fases: ejecuta la orden y vuelve a ejecutarla después de revisar cada resultado:

~~~bash
bash scripts/update_system.sh --update
~~~

El modo por fases es el recomendado cuando quieres inspeccionar cada artefacto y cada estado antes de avanzar. El modo --update-all sigue requiriendo confirmaciones y pausas de seguridad; no es una actualización desatendida.

## 6. Perfiles de compilación

Los perfiles se almacenan en ~/klipper-firmware/profiles/ y los worktrees en ~/klipper-firmware/worktrees/. Los ajustes validados están documentados en [Perfiles Manta y CB1](../hardware/manta-e3ez-perfiles.md).

El gestor toma el commit de ~/klipper como fuente. No actualiza Klipper Host ni escribe en su directorio. Tras una actualización del Host, el gestor detecta el nuevo commit, migra el .config del perfil y valida sus opciones antes de compilar.

## 7. Confirmaciones que protegen operaciones

La escritura de la Manta exige introducir exactamente:

~~~text
FLASH MANTA DFU
~~~

La sustitución del ejecutable Linux exige:

~~~text
INSTALAR CB1 MCU
~~~

En el ciclo completo puede solicitarse también la confirmación MANTA VERIFICADA después de revisar Mainsail.

Si no estás seguro, cancela. El estado de la fase se conserva para continuar después de revisar el problema.

## 8. El caso DFU get_status

En el ciclo completado de esta impresora, dfu-util mostró Error during download get_status después de Download done y File downloaded successfully. El script no aceptó el mensaje de manera aislada: verificó que la Manta volvió a enumerarse por USB, que Moonraker informó READY y que la impresora seguía inactiva.

El actualizador incluye una recuperación de estado específica para un intento interrumpido:

~~~bash
bash scripts/update_system.sh --recover-manta-dfu /ruta/al/log-dfu.log
~~~

Solo se debe utilizar cuando la fase guardada sea MANTA_DFU_FLASHING y el log realmente demuestre la descarga completa. Este comando no repite la escritura. No ignores otros errores DFU ni repitas el flasheo a ciegas.

## 9. Estado verificado en esta máquina

Ciclo completado el 21-12-2026:

| Comprobación | Resultado |
|---|---|
| Klipper Host | v0.14.0-17-g9ef7a5b01 |
| Commit | 9ef7a5b018ce7e5c35ea1a5f25ffe332d9bf9247 |
| Firmware Manta | Compilado, DFU completado y reenumeración verificada |
| MCU Linux CB1 | Instalación transaccional completada |
| SCHED_FIFO | Disponible |
| kernel.sched_rt_runtime_us | -1 y persistente |
| Moonraker | READY |
| Fase | COMPLETE |
| Reinicio del CB1 | No realizado por el actualizador |

El propietario comprobó Mainsail, sensores y funcionamiento el 22-12-2026. Los hashes de ambos artefactos están en el inventario y en la página de perfiles.

## 10. Después de actualizar

Comprueba en Mainsail:
- Klipper READY y ambas MCU conectadas.
- Temperaturas y sensores.
- Finales de carrera y sonda, si están instalados.
- Homing y movimientos lentos supervisados, con la máquina despejada.
- Ventiladores y calentadores.
- Una impresión de prueba observada.

Conserva backups, logs, manifiestos y binarios de rollback hasta tener varias impresiones sin incidencias. Consulta [Recuperación](../recovery/README.md) antes de manipular manualmente un ejecutable o repetir un flasheo.
