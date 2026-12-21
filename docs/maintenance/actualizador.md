# Actualizador automático de firmware — Ender 2 Pro / Manta E3EZ + CB1

## Alcance

`scripts/update_system.sh` es el actualizador de firmware de las dos MCU:

1. STM32G0B1 de la BIGTREETECH Manta E3EZ, mediante USB DFU.
2. MCU Linux Process del BIGTREETECH CB1, sustituyendo `/usr/local/bin/klipper_mcu` de forma transaccional.

El script acepta **Debian 12 Bookworm y Debian 13 Trixie** sobre CB1 ARM64. Bookworm es la plataforma real de esta Ender 2 Pro.

Este actualizador **no** actualiza:
- Klipper Host (código Python).
- Moonraker.
- Mainsail.
- KlipperScreen.
- Crowsnest, Obico u otros clientes.
- Paquetes Debian/Armbian, kernel, Device Tree, U-Boot o bootloader.

Esos componentes se revisan por separado desde Mainsail > Update Manager. No se debe confundir la actualización de las MCU con una actualización del sistema operativo.

## Requisitos

- BIGTREETECH CB1 identificado por Device Tree.
- Arquitectura ARM64.
- Una única MCU serie Klipper `usb-Klipper_stm32g0b1xx...`.
- Servicios `klipper`, `klipper-mcu` y `moonraker` activos.
- Moonraker indica `ready`.
- Estado de impresión inequívocamente inactivo (`standby`, `complete` o `cancelled`).
- Al menos 1 GiB libre en `/`.
- `dpkg --audit` sin errores pendientes.
- El kernel permite probar `SCHED_FIFO`; el script comprueba la política y la restaura.
- Alimentación estable y supervisión presencial.

No ejecutar el actualizador como root. Conéctate por SSH con el usuario normal del CB1 (en la instalación de referencia, `biqu`).

## Primeras comprobaciones

Desde la raíz del repositorio:

```bash
bash scripts/update_system.sh --check-platform
bash scripts/update_system.sh --check
```

Ambas órdenes son de solo lectura. La primera verifica Debian 12/13, Device Tree, arquitectura y presencia única de STM32G0B1. La segunda añade comprobaciones de servicios, estado READY, impresión inactiva, paquetes pendientes de configurar y espacio.

Para abrir el menú:

```bash
bash scripts/update_system.sh
```

O desde el menú principal del proyecto, selecciona la opción 16.

## Flujo supervisado

La opción 1 del menú ejecuta el ciclo completo. También se puede llamar con:

```bash
bash scripts/update_system.sh --update-all
```

El procedimiento guarda su fase en `~/klipper-firmware/update-state/phase`. No edites ni borres ese estado manualmente.

### 1. Copias de seguridad

Antes de compilar o programar, el script ejecuta:
- `scripts/backup.sh` como usuario normal.
- `scripts/backup_system.sh` mediante sudo.

Comprueba ambos resultados y conserva las copias fuera del CB1. El backup de sistema exige al menos 1 GiB libre y comprueba rutas críticas. Los archivos contienen configuraciones privadas: no subirlos a GitHub.

### 2. Perfiles de firmware

El gestor `scripts/firmware_manager.sh` utiliza worktrees aislados basados en el commit exacto del Klipper instalado. No modifica `~/klipper` ni actualiza el host.

Los perfiles son independientes:

| Perfil | Opciones validadas por el gestor |
|---|---|
| Manta | STM32G0B1, bootloader 8 KiB, cristal externo 8 MHz, USB PA11/PA12 |
| CB1 | Linux Process, 50 MHz, USB VID 0x1d50, PID 0x614e, serie USB 12345 |

El perfil CB1 reutiliza `~/migration-backup/klipper/.config` si existe. Si no existe, abre `make menuconfig` para crear uno nuevo.

No cambies los parámetros por intuición. Guarda y sal de menuconfig; el gestor valida las opciones antes de conservar el perfil. El firmware se compila y guarda con manifiesto y SHA256. Compilar no equivale a flashear.

### 3. Manta por USB DFU

Antes de escribir comprueba:
- artefacto `current` del perfil Manta;
- manifiesto, configuración y SHA256;
- coincidencia entre el commit compilado y el Klipper activo;
- identidad única del puerto serie;
- servicios y estado de impresión.

El script solicita la confirmación exacta:

```text
FLASH MANTA DFU
```

La Manta se programa por USB DFU usando el método de Klipper. Klipper se detiene temporalmente para liberar el puerto y se vuelve a iniciar. Después se espera a la reenumeración USB y a que Moonraker confirme READY.

No se programa la MCU Linux CB1 hasta completar esta verificación.

### 4. Pausa de verificación

El proceso se detiene para revisar Mainsail. Cuando muestre READY y la Manta esté conectada, confirma:

```text
MANTA VERIFICADA
```

Si no estás seguro, no confirmes. El ciclo puede reanudarse desde la fase guardada.

### 5. Requisito SCHED_FIFO en kernels Armbian con RT_GROUP_SCHED

Algunos kernels Armbian para CB1 se compilan con `CONFIG_RT_GROUP_SCHED=y`. En esa configuración, el servicio `klipper-mcu` puede fallar con:

```text
Got error -1 in sched_setscheduler: (1)Operation not permitted
```

Comprueba la configuración del kernel y el valor efectivo:

```bash
zgrep CONFIG_RT_GROUP_SCHED /proc/config.gz
cat /proc/sys/kernel/sched_rt_runtime_us
```

Si el kernel muestra `CONFIG_RT_GROUP_SCHED=y`, primero prueba el ajuste temporal:

```bash
sudo sysctl -w kernel.sched_rt_runtime_us=-1
sudo systemctl restart klipper-mcu
```

Confirma que `klipper-mcu` queda activo y que Moonraker vuelve a `ready`. Solo después de validar la solución, hazla persistente:

```bash
echo "kernel.sched_rt_runtime_us = -1" | sudo tee /etc/sysctl.d/10-disable-rt-group-limit.conf
sudo sysctl -p /etc/sysctl.d/10-disable-rt-group-limit.conf
```

Este ajuste desactiva el límite global de ancho de banda de tareas RT (el valor `-1` significa sin límite). Puede permitir que una tarea RT descontrolada monopolice CPU; úsalo únicamente cuando se haya confirmado que el límite del kernel impide arrancar la MCU Linux de Klipper. El actualizador exige que el valor esté activo y que el archivo persistente exista antes de sustituir `klipper_mcu`.

### 6. MCU Linux del CB1

El gestor compila `klipper.elf` en el perfil Linux y archiva el ejecutable con SHA256. El instalador:
- comprueba ELF ARM64 y dependencias;
- conserva el binario anterior y su checksum;
- solicita confirmación;
- detiene temporalmente `klipper` y `klipper-mcu`;
- sustituye el ejecutable atómicamente;
- restaura el binario anterior si se produce un error;
- vuelve a iniciar servicios y exige READY.

La confirmación solicitada es:

```text
INSTALAR CB1 MCU
```

El script no reinicia el CB1.

## Estado actual de Klipper y los módulos Happy Hare/MMU

El propietario confirmó que anteriormente utilizaba MMU/Happy Hare, pero que ya no lo usa en esta impresora. La captura de esta instalación muestra Klipper en commit `c707dd19214709dc23684b254a68e3bf69e4cfb3`, rama `master`, 148 commits por detrás de upstream y ocho entradas locales MMU sin seguimiento. El propietario ha confirmado que el MMU y Happy Hare ya no se utilizan en esta impresora.

El gestor de firmware tolera exclusivamente esas rutas MMU conocidas, porque son archivos Python auxiliares no incluidos en el worktree Git aislado usado para compilar las MCU. Cualquier otro archivo no versionado o modificación de archivos versionados detiene el proceso. Esta excepción es deliberada y limitada a los restos Happy Hare ya identificados; no significa que el actualizador instale ni utilice MMU.

No se borran ni mueven los módulos MMU. Se conservan en su ubicación actual hasta disponer de los dos backups y verificar que `printer.cfg` y sus includes no los requieren. Después se podrán archivar fuera de los repositorios activos o retirar en una tarea de limpieza separada; no forman parte del proceso de actualización de firmware.

Moonraker también tiene archivos locales sin seguimiento `mmu_server.py` y `timelapse.py`. No se tocan aquí. El segundo podría estar asociado a funciones de timelapse y requiere una comprobación separada.

## Recuperación si DFU se interrumpe

Si el estado queda como `MANTA_DFU_FLASHING`, **no vuelvas a ejecutar el flasheo ni repitas la opción 1 a ciegas**.

1. Comprueba Mainsail y el estado de Klipper.
2. Conserva el log de `~/klipper-firmware/update-logs/`.
3. Si el log demuestra que la descarga se completó, la Manta reenumeró y Klipper volvió a READY, utiliza:

```bash
bash scripts/update_system.sh --recover-manta-dfu /ruta/al/log-dfu.log
```

El comando valida la evidencia, vuelve a comprobar el estado y solicita:

```text
MANTA DFU RECUPERADO
```

No repite la escritura de firmware. Si no se puede demostrar la descarga y la recuperación, detente y revisa el log antes de cualquier intervención.

## Diagnóstico y perfiles

```bash
bash scripts/firmware_manager.sh --status
bash scripts/update_system.sh --check
```

La primera orden muestra los perfiles y artefactos actuales. La segunda comprueba el estado de la impresora sin modificarla.

## Validación posterior

Tras completar el ciclo, comprobar en Mainsail:
- Klipper READY y ambas MCU conectadas.
- Temperaturas y sensores.
- BLTouch o sonda, si está instalada.
- Homing y movimientos lentos supervisados.
- Ventiladores y calentadores.
- Una impresión de prueba supervisada.

La actualización de firmware no sustituye la validación funcional de la impresora.
