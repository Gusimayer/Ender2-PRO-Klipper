# Recuperación

Los procedimientos de recuperación se publicarán después de validar la revisión física de la Manta, los perfiles de compilación y el método de programación disponible.

## Estado actual

No hay todavía un procedimiento de flasheo habilitado en este repositorio. No se debe ejecutar ningún script de actualización de Ender 3 V2 directamente desde este proyecto.

## Requisitos para habilitar la recuperación

1. Confirmar la revisión de la BIGTREETECH Manta E3EZ.
2. Obtener las opciones de firmware actualmente usadas o evidencia de menuconfig.
3. Identificar con precisión el método DFU/USB o SD de esta revisión.
4. Verificar el firmware MCU Linux del CB1 por separado.
5. Crear y verificar backups de usuario y de sistema.
6. Ensayar el procedimiento de recuperación sin comprometer la instalación funcional.

La comunicación `/dev/serial/by-id/usb-Klipper_stm32g0b1xx_...` identifica la MCU USB reportada, pero no determina por sí sola el offset de bootloader, el reloj ni el modo de programación.
