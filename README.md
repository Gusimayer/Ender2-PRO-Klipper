# Creality Ender 2 Pro — guía técnica y mantenimiento

**BIGTREETECH Manta E3EZ + CB1 · Klipper 0.14 · Armbian / Debian 12**

Este repositorio es el manual técnico de la impresora tal como está montada: explica qué hardware tiene, qué software se ejecuta en cada pieza, cómo se comunican los componentes y cómo mantenerlos. No es solamente un diario de instalación ni una colección de comandos.

> **Estado verificado: 22-12-2026.** La Manta E3EZ y la MCU Linux del CB1 se actualizaron al commit Klipper **9ef7a5b018ce7e5c35ea1a5f25ffe332d9bf9247**. Klipper volvió a READY y el propietario confirmó el funcionamiento de Mainsail, sensores y pruebas funcionales.

## Empieza por lo que necesitas

| Quiero… | Abre esta sección |
|---|---|
| Aprender desde cero, paso a paso | [Ruta de aprendizaje](docs/aprendizaje/README.md) · [Glosario técnico](docs/aprendizaje/glosario.md) |\n| Entender cómo funciona toda la impresora | [Arquitectura: las tripas del sistema](docs/architecture/README.md) |
| Saber qué placas, procesadores y firmware tengo | [Inventario real de hardware y software](docs/hardware/inventario-sistema.md) |
| Entender los servicios que se ejecutan en el CB1 | [Arquitectura y servicios](docs/architecture/README.md#servicios-del-cb1) |
| Entender los dos firmware MCU y sus perfiles | [Perfiles Manta y CB1](docs/hardware/manta-e3ez-perfiles.md) |
| Actualizar Klipper, Moonraker o Mainsail manualmente | [Actualización manual desde Mainsail](docs/maintenance/actualizacion-manual.md) |
| Actualizar automáticamente las dos MCU | [Actualizador supervisado de firmware](docs/maintenance/actualizador.md) |
| Hacer una copia de seguridad | [Backups y privacidad](docs/maintenance/seguridad-backups.md) |
| Diagnosticar o recuperar la impresora | [Diagnóstico](docs/diagnosticos/2026-12-21.md) · [Recuperación](docs/recovery/README.md) |
| Consultar todos los documentos | [Índice general](docs/README.md) |

## Una guía para aprender desde cero\n\nLa documentación está pensada para que alguien que empieza pueda comprender la máquina sin conocimientos previos. Cada tema explica primero la idea, después muestra dónde aparece en esta impresora y, por último, enseña cómo observarla sin modificar el sistema.\n\nEmpieza por la [ruta de aprendizaje](docs/aprendizaje/README.md) y consulta el [glosario](docs/aprendizaje/glosario.md) cuando aparezca un término nuevo. Las operaciones de movimiento, calentamiento, cableado y actualización requieren supervisión adulta.\n\n## La máquina, en una mirada

| Capa | Componente instalado | Función |
|---|---|---|
| Ordenador de la impresora | BIGTREETECH CB1, ARM64 | Ejecuta el sistema operativo y los servicios de Klipper |
| Sistema operativo | Armbian 26.11.9 basado en Debian 12 Bookworm | Proporciona Linux, controladores y servicios |
| Kernel | 6.6.66-vendor-sunxi64 | Gestiona CPU, memoria, USB, GPIO y planificación |
| Firmware principal de movimiento | STM32G0B1 de la Manta E3EZ | Controla en tiempo real las señales y entradas/salidas conectadas a la placa |
| MCU Linux | Proceso klipper-mcu en el CB1 | Segundo endpoint MCU de Klipper implementado por software en Linux |
| Control de impresión | Klipper Host + Moonraker | Interpreta órdenes, coordina las MCU y expone la API |
| Interfaz web | Mainsail | Permite manejar la impresora desde el navegador |

Los detalles de cableado, pines, drivers y periféricos deben consultarse en la configuración privada de la máquina y comprobarse físicamente. El repositorio no publica credenciales ni un printer.cfg completo.

## Dos tipos de actualización distintos

**Actualización manual de aplicaciones:** desde Mainsail → Update Manager se revisan y actualizan, por separado, Klipper Host, Moonraker, Mainsail y los componentes que realmente se utilicen. Después de actualizar Klipper Host, hay que comprobar si las MCU necesitan firmware compilado para ese mismo commit.

**Actualización de firmware de las MCU:** el actualizador de este proyecto compila y programa la Manta STM32G0B1 y el ejecutable MCU Linux del CB1 desde el commit que está instalado en Klipper Host. Genera backups, manifiestos y SHA256, exige confirmaciones y verifica READY. No actualiza Debian, Armbian, el kernel, Klipper Host, Moonraker ni Mainsail.

## Acceso desde el CB1

Menú interactivo de documentación y mantenimiento:

~~~bash
cd ~/Ender2-PRO-Klipper
bash scripts/menu.sh
~~~

Comprobaciones del actualizador que no modifican el sistema:

~~~bash
bash scripts/update_system.sh --check-platform
bash scripts/update_system.sh --check
~~~

Para leer antes de actualizar:
- [Guía de actualización manual](docs/maintenance/actualizacion-manual.md)
- [Guía del actualizador de MCU](docs/maintenance/actualizador.md)
- [Política de actualizaciones](docs/maintenance/actualizaciones.md)

## Navegación

El [índice general](docs/README.md) organiza la documentación por temas. Desde el menú de terminal se puede saltar a cualquier documento por número, regresar al inicio o avanzar/retroceder entre apartados.

## Principios de mantenimiento

1. Separar sistema operativo, aplicaciones y firmware MCU: son capas distintas.
2. Antes de actualizar, respaldar y verificar; nunca usar Git clean/reset sobre los repositorios de la máquina sin revisar los archivos locales.
3. Compilar las MCU para el commit exacto de Klipper Host, no para una versión supuesta.
4. No copiar pines, offsets, corrientes, termistores ni límites desde otra impresora sin validarlos.
5. Conservar los binarios anteriores y los logs hasta que la máquina haya superado pruebas de impresión.

Consulta el [historial de cambios](CHANGELOG.md) para saber cómo evoluciona el repositorio.
