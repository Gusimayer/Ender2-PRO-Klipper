# Reutilización del proyecto Ender 3 V2 — origen de la arquitectura de mantenimiento

[Inicio](../../README.md) · [Índice](../README.md) · [Arquitectura actual](../architecture/README.md) · [Actualizador MCU](actualizador.md)

Proyecto de referencia: [Gusimayer/Ender3-V2-Klipper](https://github.com/Gusimayer/Ender3-V2-Klipper).

Este documento explica de dónde procede parte de la arquitectura de mantenimiento. Ya no describe tareas pendientes de portar: los scripts se adaptaron al CB1 de esta Ender 2 Pro y el ciclo de actualización de ambas MCU se completó el 21-12-2026.

## Qué se reutilizó

- Perfiles de firmware independientes para Manta STM32G0B1 y CB1 Linux Process.
- Worktrees Git aislados para compilar desde un commit concreto de Klipper.
- Manifiestos, commit de origen, hash de configuración y SHA256 de cada artefacto.
- Programación de la Manta por USB DFU con preflight, log y verificación de reenumeración.
- Instalación transaccional de klipper-mcu en el CB1 con copia del ejecutable anterior y rollback.
- Actualizador por fases, backups, diagnóstico de solo lectura y menú de utilidades.

## Qué se adaptó a Ender 2 Pro

| Área | Decisión aplicada |
|---|---|
| Impresora | Ender 2 Pro, no Ender 3 V2 |
| Controladora | BIGTREETECH Manta E3EZ + CB1 |
| Sistema operativo | Armbian / Debian 12 Bookworm, kernel vendor existente |
| Klipper Host | El commit activo de esta instalación es la fuente de compilación |
| Archivos locales | Se preservan los módulos Happy Hare/MMU antiguos y conocidos; no se limpian con Git |
| Copias | Rutas y nombre específicos de Ender 2 Pro |
| Configuración de máquina | No se copian pines, recorrido, límites, termistores ni offsets de la Ender 3 V2 |

## Resultado real en esta impresora

El 21-12-2026 se completó el ciclo de firmware desde Klipper v0.14.0-17-g9ef7a5b01:

- Manta STM32G0B1: compilación, USB DFU, reenumeración y READY verificados.
- CB1 Linux MCU: ejecutable ELF AArch64 instalado transaccionalmente y READY confirmado.
- El ejecutable anterior de la MCU Linux quedó conservado para rollback.
- El propietario verificó Mainsail, sensores y funcionamiento el 22-12-2026.

Los parámetros de ambos perfiles y los SHA256 están registrados en [Perfiles MCU](../hardware/manta-e3ez-perfiles.md).

## Qué no debe reutilizarse

La reutilización de herramientas de mantenimiento no significa que se puedan copiar los archivos propios de otra impresora. No trasladar desde Ender 3 V2:
- printer.cfg, macros ni includes;
- mapeo de pines y conectores;
- parámetros de motores y drivers;
- dimensiones, límites y velocidades;
- offsets, sondas, termistores ni límites térmicos.

Toda esa información debe salir de la máquina física y de su configuración activa.

## Navegación

[← Índice general](../README.md) · [↑ Inicio](../../README.md) · [Arquitectura actual](../architecture/README.md) · [Actualizador MCU](actualizador.md)
