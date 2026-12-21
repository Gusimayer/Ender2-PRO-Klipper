# Configuración de la impresora

Esta sección contendrá la configuración específica de la Ender 2 Pro.

Todavía no se publica un `printer.cfg` operativo porque hay que cotejar la configuración activa con el cableado real. En los archivos actuales aparecen referencias a periféricos y funciones (por ejemplo Eddy, MMU, Sonar y ADXL) cuya presencia física en esta máquina no está confirmada.

## Revisión necesaria antes de crear printer.cfg

- Modelo exacto y revisión de la placa Manta E3EZ.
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
