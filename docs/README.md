# Documentación — Ender 2 Pro Klipper

## Inicio del proyecto
- [Plan de trabajo y estado de validación](PLAN.md)

## Hardware
- [Inventario del sistema CB1 / Manta E3EZ](hardware/inventario-sistema.md)
- [Perfiles MCU de referencia para Manta E3EZ y CB1](hardware/manta-e3ez-perfiles.md)

## Diagnósticos
- [Informe de diagnóstico del 21-12-2026](diagnosticos/2026-12-21.md)

## Instalación y software
- [Línea base Bookworm y estrategia Trixie](installation/linea-base.md)

## Configuración
- [Configuración de impresora: requisitos de validación](configuration/README.md)

## Mantenimiento
- [Actualizador de firmware Bookworm/Trixie](maintenance/actualizador.md)
- [Política de actualizaciones](maintenance/actualizaciones.md)
- [Adaptación de la arquitectura del proyecto Ender 3 V2](maintenance/reutilizacion-ender3-v2.md)
- [Copias de seguridad y privacidad](maintenance/seguridad-backups.md)

## Recuperación
- [Estado y requisitos para habilitar la recuperación](recovery/README.md)

## Herramientas
Desde la raíz del repositorio:

```bash
bash scripts/menu.sh
```

El menú permite navegar por la documentación, ejecutar un diagnóstico de solo lectura, crear backups y abrir el actualizador de firmware. El actualizador admite Debian 12 Bookworm y Debian 13 Trixie; su primera ejecución en esta impresora queda pendiente de validar los perfiles y el estado de los backups.
