# Reutilización del proyecto Ender 3 V2

Proyecto de referencia: [Gusimayer/Ender3-V2-Klipper](https://github.com/Gusimayer/Ender3-V2-Klipper), rama de trabajo `maintenance/update-system-v2`.

La instalación Ender 2 Pro utiliza el mismo conjunto base declarado: BIGTREETECH Manta E3EZ + CB1. Por eso podemos reutilizar la arquitectura de mantenimiento del proyecto hermano, pero no sus archivos de configuración de impresora.

## Componentes técnicos reutilizables

### Firmware Manager

El proyecto hermano separa la compilación en perfiles aislados:
- Manta STM32G0B1.
- CB1 Linux Process.

Cada perfil mantiene su propio `.config`, worktree, artefactos, manifiesto, commit de origen y SHA256. Compilar no instala ni flashea automáticamente. También conserva los artefactos anterior y actual para facilitar una comparación.

Esta arquitectura se mantendrá en Ender 2 Pro. Los parámetros de perfil se deben verificar con la unidad actual antes de habilitar compilaciones operativas.

### Programación de la Manta

El proyecto hermano utiliza la ruta DFU por USB de Klipper, con comprobación del artefacto, manifiesto, SHA256, identidad del dispositivo, estado READY y estado de impresión. Detiene Klipper temporalmente para liberar el puerto, registra la operación y comprueba la reenumeración y el retorno a READY.

La implementación Ender 2 Pro deberá conservar estas salvaguardas, pero no se publicará ni habilitará el flasheador hasta verificar el bootloader, reloj, comunicación y revisión de placa.

### MCU Linux del CB1

El instalador de referencia reemplaza el ejecutable MCU Linux de forma transaccional:
- verifica que el artefacto sea ELF ARM64;
- comprueba dependencias dinámicas;
- conserva el binario anterior y su SHA256;
- detiene servicios de forma controlada;
- instala el nuevo ejecutable;
- restaura el anterior si falla la operación;
- exige que Klipper vuelva a READY.

Este comportamiento se adoptará, ajustando rutas y unidades al CB1 actual.

### Actualizador por fases

El actualizador de Ender 3 V2 utiliza un estado persistente para evitar repetir a ciegas una etapa de firmware. El nuevo actualizador deberá separar, como mínimo:
1. preflight no destructivo;
2. backup de usuario y sistema;
3. compilación y validación de artefactos;
4. programación de la Manta, si está justificada;
5. comprobación manual de Mainsail y READY;
6. actualización de MCU Linux CB1, si está justificada;
7. verificación final.

No se ejecutarán las actualizaciones de Klipper Host, Moonraker, Mainsail ni paquetes del sistema dentro del flasheador MCU.

## Adaptaciones obligatorias para Ender 2 Pro

| Área | Proyecto Ender 3 V2 | Adaptación necesaria |
|---|---|---|
| Impresora | Ender 3 V2 | Ender 2 Pro |
| Placa/SBC | Manta E3EZ + CB1 | Mismo conjunto declarado; verificar revisión |
| Sistema | Debian 13 Trixie | Bookworm 12 como plataforma inicial |
| Kernel | Kernel vendor Armbian de su instalación | Conservar 6.6.66-vendor-sunxi64 salvo procedimiento probado |
| Klipper | Rama y commit del proyecto anterior | Usar el commit observado en el CB1 actual como línea base |
| Árbol de trabajo | El script de referencia exige árbol limpio | Preservar y clasificar los módulos MMU locales sin seguimiento |
| Backup | Rutas Ender 3 V2 | Rutas y nombre Ender 2 Pro |
| Configuración de máquina | Ender 3 V2 | No reutilizar pines, recorrido, límites ni offsets |

## Particularidad crítica del Klipper actual

En la captura de 21-12-2026:
- Klipper está en commit `c707dd19214709dc23684b254a68e3bf69e4cfb3`.
- El repositorio está 148 commits detrás de `origin/master`.
- El árbol contiene módulos MMU sin seguimiento.
- Moonraker reporta la versión con sufijo `-dirty`.

El proyecto hermano rechaza compilar si encuentra cambios locales en el repositorio de origen. No se debe relajar esa protección sin sustituirla por una estrategia explícita de preservación y reproducibilidad.

La nueva implementación debe respaldar primero el árbol completo, identificar los módulos MMU y compilar en un worktree separado fijado al commit que usa el host, siempre que se demuestre que no hay cambios versionados que afecten al código MCU. No ejecutar `git pull`, `git reset`, `git clean` ni cambiar de rama en el Klipper operativo.

## Estado

La documentación de referencia se ha recuperado y adaptado. Los scripts de firmware y actualización aún no se han portado ni habilitado para la Ender 2 Pro.
