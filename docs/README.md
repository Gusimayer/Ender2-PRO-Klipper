# Índice general de documentación

[Inicio del proyecto](../README.md) · [Arquitectura de la máquina](architecture/README.md)

Esta documentación está organizada para que el propietario pueda empezar por entender la máquina y, después, mantenerla sin confundir las distintas capas de software y firmware.

## 1. Aprende desde cero\n\n- [Ruta de aprendizaje paso a paso](aprendizaje/README.md)\n- [Glosario técnico](aprendizaje/glosario.md)\n\n## 2. Conoce la máquina

- [Arquitectura: cómo funciona Ender 2 Pro + Manta E3EZ + CB1](architecture/README.md)
- [Inventario de hardware y software realmente instalado](hardware/inventario-sistema.md)
- [Perfiles de firmware MCU Manta y CB1](hardware/manta-e3ez-perfiles.md)
- [Configuración de impresora y datos que deben verificarse](configuration/README.md)
- [Línea base de Armbian, Klipper y servicios](installation/linea-base.md)

## 3. Mantén y actualiza la máquina

- [Actualización manual de aplicaciones desde Mainsail](maintenance/actualizacion-manual.md)
- [Actualizador supervisado de firmware Manta + CB1](maintenance/actualizador.md)
- [Política: qué actualizar, en qué orden y qué no mezclar](maintenance/actualizaciones.md)
- [Backups, integridad y privacidad](maintenance/seguridad-backups.md)

## 4. Diagnóstico y recuperación

- [Diagnóstico inicial histórico del 21-12-2026](diagnosticos/2026-12-21.md)
- [Recuperación y rollback](recovery/README.md)

## 5. Desarrollo y trazabilidad del proyecto

- [Plan de trabajo y validación pendiente](PLAN.md)
- [Reutilización de la arquitectura del proyecto Ender 3 V2](maintenance/reutilizacion-ender3-v2.md)
- [Historial de cambios](../CHANGELOG.md)

## Herramientas desde el CB1

Desde la raíz del repositorio:

~~~bash
bash scripts/menu.sh
~~~

El menú ofrece navegación por todos los documentos, diagnóstico de solo lectura, backups y acceso al actualizador. En los documentos, las teclas de navegación permiten volver al índice, al inicio, ir al apartado anterior/siguiente o saltar directamente a otro número.

Para obtener información actualizada del sistema:

~~~bash
bash scripts/diagnostico.sh
bash scripts/firmware_manager.sh --status
bash scripts/update_system.sh --check
~~~

El diagnóstico es de solo lectura. El estado de firmware permite consultar perfiles y artefactos sin flashear. El preflight de actualización no instala ni modifica nada.
