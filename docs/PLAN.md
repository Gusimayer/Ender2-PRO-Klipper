# Plan de trabajo

## Fase 1 — Inventario y protección de la instalación
- [x] Crear la estructura inicial del repositorio.
- [x] Registrar Armbian Bookworm, kernel y arquitectura.
- [x] Registrar versiones y estado Git de Klipper.
- [x] Registrar los archivos MMU locales que deben preservarse.
- [x] Añadir diagnóstico de solo lectura.
- [x] Añadir backup privado de árboles de usuario.
- [x] Añadir backup privilegiado de sistema y validación de rutas críticas.
- [x] Añadir menú interactivo de navegación y utilidades.
- [x] Añadir CI para comprobar sintaxis Bash.
- [ ] Ejecutar el backup en el CB1 y copiarlo fuera del dispositivo.
- [x] Ejecutar y registrar el diagnóstico inicial actualizado.\n- [ ] Investigar `crowsnest.service` en estado failed.\n- [ ] Confirmar si el servicio Sonar debe estar activo en esta impresora.\n- [ ] Identificar la procedencia y el uso de los módulos MMU locales de Klipper y Moonraker.

## Fase 2 — Identificación física y configuración
- [ ] Confirmar revisión de Manta E3EZ.
- [ ] Revisar `printer.cfg` activo e includes localmente, sin publicarlos.
- [ ] Identificar motores, drivers, sensores, calentadores, ventiladores y finales de carrera.
- [ ] Crear configuración propia de Ender 2 Pro y validar cada sección.
- [ ] Confirmar periféricos realmente instalados y retirar referencias obsoletas de forma controlada.

## Fase 3 — Firmware reproducible
- [ ] Confirmar configuración STM32G0B1 (bootloader, reloj, comunicación).
- [ ] Confirmar perfil MCU Linux CB1.
- [ ] Crear perfiles aislados y manifiestos de compilación.
- [ ] Añadir preflight de solo lectura.
- [ ] Añadir flasheo con confirmación, logs y recuperación.
- [ ] Probar que Klipper vuelve a READY.

## Fase 4 — Mantenimiento
- [ ] Actualizador compatible con Bookworm.
- [ ] Compatibilidad Trixie como plataforma separada y probada.
- [ ] Actualizaciones de Klipper, Moonraker y frontends diferenciadas del firmware.
- [ ] Diagnóstico ampliado y registro de versiones.
- [ ] Documentación de backup y restauración probada.

## Fase 5 — Validación final
- [ ] Pruebas de sensores y temperaturas.
- [ ] Homing y movimientos a baja velocidad supervisados.
- [ ] Calibración mecánica y de extrusión.
- [ ] Resonancias/Input Shaper solo si hay acelerómetro conectado y validado.
- [ ] Impresión de prueba supervisada.
- [ ] Revisión de toda la documentación y enlaces.

## Regla de avance

No se marcará como completada una tarea solo porque el archivo exista. Se marcará cuando el procedimiento haya sido probado en esta máquina y exista evidencia verificable.
