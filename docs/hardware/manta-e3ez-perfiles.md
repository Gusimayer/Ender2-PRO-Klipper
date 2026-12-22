# BIGTREETECH Manta E3EZ + CB1 — perfiles MCU verificados

[Inicio](../../README.md) · [Índice](../README.md) · [Inventario](inventario-sistema.md) · [Actualizador](../maintenance/actualizador.md)

Los dos perfiles de firmware se guardan por separado y se compilan en worktrees aislados. No se comparte el archivo .config del MCU STM32 con el perfil Linux del CB1.

## 1. MCU principal de la Manta E3EZ

| Parámetro | Valor utilizado |
|---|---|
| Arquitectura | STM32 |
| Microcontrolador | STM32G0B1 |
| Bootloader | 8 KiB |
| Inicio de firmware | 0x08002000 |
| Reloj | Cristal externo de 8 MHz |
| Comunicación | USB PA11/PA12 |
| Método de actualización utilizado | USB DFU desde el puerto Klipper |

Estas opciones están validadas por el perfil que el gestor compiló y por la programación DFU completada en esta unidad. No se infieren únicamente del nombre del puerto USB.

### Resultado de compilación y flasheo

- Versión de firmware: v0.14.0-17-g9ef7a5b01.
- Commit: 9ef7a5b018ce7e5c35ea1a5f25ffe332d9bf9247.
- SHA256 del artefacto: 24aba4e774a8fb93cd9c10520f7b558c791028655d99bcd2bcabaafbc43b59c3.
- Resultado: descarga DFU completada, Manta reenumerada por USB y Klipper READY confirmado.

Durante este ciclo, dfu-util devolvió Error during download get_status después de File downloaded successfully. El script reconoció el caso documentado, pero solo aceptó el resultado después de verificar la reenumeración de la Manta y READY. No se debe ignorar ese mensaje de forma general si no se cumplen también esas comprobaciones.

## 2. MCU Linux del CB1

No es un chip adicional: es el proceso klipper-mcu que corre en Linux/AArch64 en el CB1.

| Parámetro | Valor utilizado |
|---|---|
| Tipo de objetivo | Linux process |
| Frecuencia | 50 MHz |
| USB VID | 0x1d50 |
| USB PID | 0x614e |
| Número de serie USB | 12345 |
| Ejecutable instalado | /usr/local/bin/klipper_mcu |
| Servicio | klipper-mcu.service |

### Resultado de compilación e instalación

- Versión de firmware: v0.14.0-17-g9ef7a5b01.
- Commit: 9ef7a5b018ce7e5c35ea1a5f25ffe332d9bf9247.
- SHA256 del nuevo ejecutable: 8456e3c39b27a0606697a6b7a22d3524e7bc9bd568c440a7cb431521aa69d617.
- Resultado: ejecutable ELF ARM64 instalado de forma transaccional, servicios recuperados y Klipper READY confirmado.
- El ejecutable anterior se conservó como rollback en /usr/local/bin/klipper_mcu.previous-20261221-200416-111495.

## 3. Cómo guarda y migra los perfiles el proyecto

Los archivos locales de perfil se encuentran en:

- ~/klipper-firmware/profiles/manta-stm32g0b1/.config
- ~/klipper-firmware/profiles/cb1-linux/.config

El firmware_manager.sh crea worktrees Git separados a partir del commit instalado en ~/klipper. Antes de compilar:
1. Comprueba el estado del árbol activo de Klipper y solo tolera los restos MMU conocidos.
2. Migra el perfil al commit nuevo cuando corresponde.
3. Ejecuta make olddefconfig.
4. Valida las opciones críticas de cada perfil.
5. Compila en el worktree aislado.
6. Archiva el binario, manifiesto y SHA256.

Así se evita utilizar accidentalmente el commit de otra versión o sobrescribir el árbol activo de Klipper Host.

## 4. Reglas para cambios futuros

- No cambies bootloader, cristal, USB, VID/PID o número de serie por intuición.
- No copies un .config de otra placa aunque sea del mismo modelo.
- No flashees un binario sin revisar manifiesto, commit de origen, perfil y SHA256.
- Después de actualizar Klipper Host, vuelve a compilar las MCU para el commit exacto instalado.
- Mantén los perfiles y artefactos anteriores hasta completar las pruebas funcionales.

Para el procedimiento completo, consulta [el actualizador de firmware](../maintenance/actualizador.md).
