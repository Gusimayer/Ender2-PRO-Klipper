# Plan de trabajo y estado de validación

[Inicio](../README.md) · [Índice](README.md) · [Arquitectura](architecture/README.md)

Este plan separa lo ya probado en la máquina de las tareas que todavía necesitan inspección física o documentación adicional. La existencia de un archivo no se considera prueba de que una función esté instalada o sea operativa.

## Fase 1 — Inventario y protección

- [x] Crear estructura y herramientas del repositorio.
- [x] Identificar CB1, Armbian Bookworm, kernel y arquitectura.
- [x] Registrar estado inicial de Klipper y módulos locales no versionados.
- [x] Crear diagnóstico de solo lectura.
- [x] Crear backup de usuario y backup privilegiado con SHA256.
- [x] Conservar los binarios de rollback de firmware tras la instalación.\n- [ ] Copiar las copias de seguridad más recientes y sus SHA256 fuera del CB1 y verificarlas en otro equipo.
- [x] Documentar la arquitectura funcional y los límites de lo que está confirmado.

## Fase 2 — Firmware reproducible

- [x] Crear perfiles separados Manta STM32G0B1 y CB1 Linux.
- [x] Validar las opciones críticas de ambos perfiles.
- [x] Compilar los dos perfiles desde el commit instalado en Klipper Host.
- [x] Archivar artefactos, manifiestos y hashes.
- [x] Flashear Manta por USB DFU.
- [x] Verificar reenumeración de Manta y Klipper READY.
- [x] Instalar MCU Linux CB1 con sustitución transaccional y rollback conservado.
- [x] Confirmar klipper, klipper-mcu y moonraker activos.
- [x] Confirmar funcionamiento de Mainsail y pruebas funcionales por el propietario.

## Fase 3 — Configuración específica de la Ender 2 Pro

- [ ] Registrar revisión exacta de la Manta E3EZ.
- [ ] Auditar localmente printer.cfg y todos sus includes.
- [ ] Documentar drivers, motores, pines, finales de carrera y termistores desde evidencia física.
- [ ] Confirmar qué sonda, sensores y periféricos están conectados.
- [ ] Documentar límites mecánicos, recorridos y configuración térmica.
- [ ] Publicar solo fragmentos de configuración sin credenciales ni datos privados.

## Fase 4 — Servicios auxiliares

- [ ] Revalidar si KlipperScreen y Obico siguen instalados y se utilizan.
- [ ] Diagnosticar Crowsnest, que apareció failed en el diagnóstico inicial.
- [ ] Confirmar si Sonar se utiliza en esta impresora.
- [ ] Revisar los restos locales Happy Hare/MMU y Moonraker sin eliminarlos antes de verificar sus includes y dependencias.

## Fase 5 — Mantenimiento a largo plazo

- [x] Documentar actualización manual de aplicaciones desde Mainsail.
- [x] Documentar actualización supervisada de ambas MCU.
- [x] Documentar backups, comprobaciones, logs y recuperación.
- [ ] Ensayar una restauración de backup en un entorno seguro.
- [ ] Completar pruebas de impresión representativas tras un periodo de uso.
- [ ] Evaluar Trixie como plataforma independiente; no migrar por el mero hecho de que el script admita esa versión.

## Regla de avance

No se marca como completada una tarea solo porque el archivo exista. Se marca cuando el procedimiento se ha probado en esta máquina y hay evidencia verificable.
