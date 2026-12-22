# Historial de cambios\n\n## 2026-12-22 — ampliación didáctica\n\n- Añadida una ruta de aprendizaje por etapas, con ejercicios de observación de solo lectura y preguntas de comprensión.\n- Añadido un glosario técnico con explicaciones sencillas y relacionadas con esta máquina.\n- Incorporadas reglas claras de seguridad para distinguir exploración, tareas acompañadas y operaciones reservadas a personal responsable.\n- Ampliados los enlaces de navegación y el menú de terminal para acceder a la ruta de aprendizaje y al glosario.\n

## 2026-12-22

### Reorganización documental
- El repositorio pasa a organizarse como manual técnico de la máquina: arquitectura, hardware, software, servicios y mantenimiento.
- Añadido mapa funcional de CB1, Klipper Host, Moonraker, Mainsail, MCU Linux y STM32G0B1.
- Añadidas guías separadas para actualización manual desde Mainsail y actualización supervisada de firmware MCU.
- Actualizados inventario, línea base, perfiles MCU, recuperación y plan de validación con el resultado real del ciclo completado.
- Añadida navegación por índice y acceso directo a documentos desde el menú de terminal.
- El diagnóstico del 21-12-2026 queda identificado como histórico, anterior a la actualización.

### Estado técnico documentado
- Klipper Host v0.14.0-17-g9ef7a5b01.
- Manta STM32G0B1 y MCU Linux CB1 compiladas desde el mismo commit y verificadas.
- Moonraker READY y pruebas funcionales confirmadas por el propietario.

## 2026-12-21

### Añadido
- Inicialización de la documentación del proyecto Ender 2 Pro + Manta E3EZ + CB1.
- Registro de la línea base Armbian / Debian 12 Bookworm y kernel vendor.
- Diagnóstico de solo lectura.
- Backup privado de árboles de usuario y backup privilegiado del sistema con manifiestos y SHA256.
- Menú interactivo de navegación y utilidades.
- Gestor de firmware con worktrees aislados, manifiestos y SHA256.
- Flasheo Manta por USB DFU e instalación transaccional de MCU Linux CB1.
- Compatibilidad de scripts con Debian 12 Bookworm y Debian 13 Trixie.
- Workflow de GitHub Actions para comprobar sintaxis y detección de plataforma.
