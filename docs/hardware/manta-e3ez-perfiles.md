# BIGTREETECH Manta E3EZ — perfiles MCU

La impresora utiliza una Manta E3EZ con CB1. La MCU USB se identifica en el host como STM32G0B1:

```text
usb-Klipper_stm32g0b1xx_340036001750425938323120-if00
```

Esto confirma la familia de MCU que Klipper anuncia en USB, pero no verifica por sí solo todos los parámetros de compilación.

## Perfil de referencia procedente del proyecto hermano Ender3-V2-Klipper

En el proyecto Ender 3 V2 con Manta E3EZ se utilizó este perfil de Klipper para la placa:

- Arquitectura: STM32.
- MCU: STM32G0B1.
- Bootloader: 8 KiB (flash start 0x08002000).
- Reloj: cristal externo de 8 MHz.
- Comunicación: USB en PA11/PA12.

Para la MCU Linux del CB1, el perfil de referencia del proyecto hermano fue:

- Linux process.
- CLOCK_FREQ = 50 MHz.
- USB VID = 0x1d50.
- USB PID = 0x614e.
- Número de serie USB = 12345.

**Estos valores son referencias de una instalación Manta E3EZ + CB1 distinta. No se declaran todavía como configuración confirmada de esta unidad.** Antes de generar cualquier binario, cotejar con la configuración del firmware actualmente instalado, la revisión física de la placa y la documentación del fabricante.

## Prohibiciones antes de validar

- No ejecutar `make flash`.
- No copiar un `.config` de firmware sin comprobarlo.
- No asumir que una identificación USB confirma offset, reloj o método DFU.
- No utilizar scripts del repositorio Ender 3 V2 directamente desde esta máquina.

Tras la validación se incorporarán perfiles separados, manifiestos reproducibles y comprobación SHA256.
