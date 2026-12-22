# Política de actualizaciones — qué se actualiza y cómo

[Inicio](../../README.md) · [Índice](../README.md) · [Arquitectura](../architecture/README.md) · [Guía manual](actualizacion-manual.md) · [Actualizador MCU](actualizador.md)

## La regla más importante: no existe una única actualización

La impresora está formada por varias capas. Actualizar Klipper Host no es lo mismo que actualizar el firmware de la Manta ni actualizar Armbian. Cada operación tiene su propio mecanismo y sus propios riesgos.

| Capa | Qué contiene | Cómo se actualiza |
|---|---|---|
| Sistema operativo | Armbian, paquetes Debian, kernel, Device Tree y arranque | Administración del sistema, por separado y con copia de seguridad |
| Klipper Host | Código Python que coordina la impresión | Manualmente desde Mainsail → Update Manager |
| Moonraker | API entre Mainsail y Klipper | Mainsail → Update Manager |
| Interfaz y complementos | Mainsail, KlipperScreen, Obico, Crowsnest u otros que se utilicen | Mainsail → Update Manager o método propio del componente |
| MCU principal | Firmware STM32G0B1 en la Manta | Actualizador de este proyecto; USB DFU |
| MCU Linux | Ejecutable klipper-mcu del CB1 | Actualizador de este proyecto; instalación transaccional |

El actualizador de MCU no descarga ni instala actualizaciones APT y no modifica Klipper Host, Moonraker, Mainsail, kernel ni Armbian.

## Orden recomendado para una actualización normal

1. Comprueba el estado de la impresora y crea backups verificados.
2. Actualiza manualmente un componente de software desde Mainsail Update Manager, sin mezclarlo con una actualización de sistema operativo.
3. Espera a que Klipper vuelva a READY y comprueba la consola.
4. Si se actualizó Klipper Host, compila y actualiza ambas MCU con el firmware correspondiente al commit exacto del Host.
5. Comprueba sensores, temperaturas, sonda, homing y movimientos de forma supervisada.
6. Conserva los logs, manifiestos, binarios previos y backups externos.

No es obligatorio actualizar todos los componentes cada vez. Lee los cambios y las dependencias antes de aceptar una actualización.

## Bookworm y Trixie

La instalación real de esta Ender 2 Pro es Armbian 26.11.9 / Debian 12 Bookworm, con kernel vendor 6.6.66-vendor-sunxi64. El actualizador de MCU reconoce Debian 12 Bookworm y Debian 13 Trixie sobre CB1 ARM64.

La admisión de Trixie por el script no significa que esta impresora haya migrado a Trixie ni que se deba migrar. Las actualizaciones del kernel, Device Tree, U-Boot y Armbian requieren una evaluación independiente de compatibilidad con CB1.

## Requisitos para firmware MCU

- Impresora en reposo y Moonraker en READY.
- Alimentación estable y supervisión presencial.
- Al menos 1 GiB libre en la raíz.
- Paquetes dpkg sin operaciones pendientes.
- Backup de usuario y backup privilegiado verificados.
- Perfil de firmware validado y compilado desde el commit instalado.
- SHA256 del artefacto y manifiesto comprobados.
- Confirmación explícita de cada operación de escritura.
- Verificación de reenumeración de la Manta y READY tras programarla.
- Rollback disponible para el ejecutable MCU Linux del CB1.

## Archivos locales no versionados

El árbol activo de Klipper conserva módulos antiguos Happy Hare/MMU sin seguimiento que el propietario confirmó que ya no utiliza. El gestor de firmware tolera exclusivamente las rutas conocidas y no las elimina. No ejecutar git clean, git reset --hard ni borrar esos archivos como parte de una actualización.

Moonraker también conserva archivos locales sin seguimiento. Revisarlos por separado; no asumir que son prescindibles.

## Política del ajuste RT

Esta unidad necesita kernel.sched_rt_runtime_us=-1 con CONFIG_RT_GROUP_SCHED=y para que klipper-mcu pueda usar SCHED_FIFO. No cambiar o retirar el ajuste sin probar antes el arranque y la comunicación del MCU Linux. El valor -1 desactiva el límite global de tiempo RT y tiene el riesgo de que una tarea RT defectuosa monopolice la CPU.

## Documentación relacionada

- [Actualizar aplicaciones manualmente desde Mainsail](actualizacion-manual.md)
- [Actualizar Manta y CB1 con el asistente](actualizador.md)
- [Backups](seguridad-backups.md)
- [Recuperación](../recovery/README.md)
