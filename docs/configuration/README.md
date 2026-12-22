# Configuración de la impresora

[Inicio](../../README.md) · [Índice](../README.md) · [Arquitectura](../architecture/README.md) · [Inventario](../hardware/inventario-sistema.md)

Esta sección explica qué información debe contener la configuración específica de la Ender 2 Pro y qué aspectos siguen pendientes de documentar públicamente.

## Estado actual

Klipper y las dos MCU están operativos, y el propietario ha confirmado las pruebas funcionales. Sin embargo, no se publica aquí un printer.cfg completo: hay que cotejar la configuración activa con el cableado real y retirar cualquier dato privado antes de compartir fragmentos.

En los archivos de configuración locales aparecen referencias a periféricos y funciones como Eddy, MMU, Sonar y ADXL. Su presencia en un archivo no demuestra que estén conectados o activos en esta impresora.

## Revisión necesaria para documentar la máquina

- Modelo exacto y revisión física de la placa Manta E3EZ.
- Drivers instalados y orientación/corriente de cada motor.
- Pines y conectores usados para X, Y, Z y extrusor.
- Finales de carrera y posible sonda.
- Hotend, termistor y cartucho calefactor.
- Cama caliente, termistor y MOSFET/cableado.
- Dimensiones útiles y límites de movimiento.
- Sentido de giro, pasos/rotación y extrusión.
- Ventiladores y sus funciones.
- Periféricos realmente instalados.

No copies directamente una configuración de Ender 3 V2 ni la configuración de ejemplo de una Ender 2 Pro con placa Creality de fábrica: la asignación de pines de Manta E3EZ es diferente.

Los cambios se harán por bloques pequeños, con copia de seguridad, validación de sintaxis y pruebas controladas desde Mainsail.

## Navegación

[← Índice general](../README.md) · [↑ Inicio](../../README.md) · [Arquitectura](../architecture/README.md) · [Inventario](../hardware/inventario-sistema.md)
