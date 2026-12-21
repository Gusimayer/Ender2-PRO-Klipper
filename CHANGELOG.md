# Historial de cambios

## 2026-12-21

### Añadido
- Inicialización de la documentación del proyecto Ender 2 Pro + Manta E3EZ + CB1.
- Registro de la línea base Armbian 26.5.1 / Debian 12 Bookworm / kernel 6.6.66-vendor-sunxi64.
- Política de mantenimiento conservadora: no actualizar Klipper ni flashear MCU hasta revisar los cambios locales y validar la configuración de hardware.
- Diagnóstico inicial de solo lectura.

### Ampliación
- Menú interactivo para navegar por la documentación y lanzar utilidades bajo elección explícita.
- Backup privado de árboles de usuario que conserva archivos no versionados.
- Backup privilegiado con manifiesto, SHA256 y comprobación de integridad para futuras operaciones de recuperación.
- Documentación de la arquitectura reutilizable del proyecto Ender 3 V2 y de las adaptaciones necesarias para Bookworm.
- Workflow de GitHub Actions para comprobar sintaxis de scripts Bash.

- Actualizador de firmware adaptado a Debian 12 Bookworm y Debian 13 Trixie.
- Gestor de firmware con worktrees aislados, manifiestos y SHA256.
- Flasheo Manta por USB DFU e instalación transaccional de MCU Linux CB1.
- Backups de usuario y sistema previos al ciclo de firmware.
- Pruebas CI de regresión para aceptación de Bookworm/Trixie y rechazo de otras distribuciones.
- Opción del actualizador integrada en el menú principal.
