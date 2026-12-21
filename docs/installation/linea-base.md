# Línea base de software

Fecha de captura: 21-12-2026.

## Sistema operativo

- Armbian 26.5.1 Bookworm.
- Debian GNU/Linux 12 (Bookworm).
- Kernel vendor: `6.6.66-vendor-sunxi64`.
- Arquitectura: ARM64.
- SBC: BIGTREETECH CB1.

## Estrategia Bookworm y Trixie

La instalación actual se conserva en Bookworm. No existe una necesidad demostrada de migrar ahora a Debian 13 Trixie.

El repositorio debe separar:
- compatibilidad de scripts con Bookworm;
- compatibilidad de scripts con Trixie;
- kernel y Device Tree proporcionados por Armbian/BIGTREETECH;
- actualizaciones de Klipper y sus MCU.

No se debe instalar un kernel genérico de Debian para intentar obtener la versión de kernel asociada a Trixie. La compatibilidad del kernel vendor con CB1, Wi-Fi, USB, GPIO, SPI, I2C y periféricos tiene prioridad.

## Klipper

- Versión declarada: `v0.13.0-699-gc707dd192`.
- Commit local: `c707dd19214709dc23684b254a68e3bf69e4cfb3`.
- Rama: `master`.
- Estado upstream: 148 commits por detrás en la captura.
- Estado local: `dirty`, por archivos MMU sin seguimiento.

No actualizar hasta:
1. respaldar íntegramente el repositorio Klipper, incluidos archivos no versionados;
2. determinar de dónde proceden los módulos MMU;
3. comprobar si la configuración activa depende de ellos;
4. revisar el diff de la actualización propuesta;
5. planificar una validación y reversión.

## Segunda captura de diagnóstico — 21-12-2026\n\nServicios principales:\n- `klipper.service`: active/enabled.\n- `klipper-mcu.service`: active/enabled.\n- `moonraker.service`: active/enabled.\n- `KlipperScreen.service`: active/enabled.\n- `moonraker-obico.service`: active/enabled.\n\nServicios auxiliares:\n- `crowsnest.service`: failed/enabled. Debe investigarse con `systemctl status crowsnest` y `journalctl -u crowsnest -b`; no asumir que la causa sea una cámara ausente.\n- `sonar.service`: inactive/enabled. Confirmar si Sonar se usa realmente antes de activarlo.\n\n## Repositorios auxiliares

- `klipper.service`
- `klipper-mcu.service`
- `moonraker.service`
- `KlipperScreen.service`
- `moonraker-obico.service`

El diagnóstico detallado posterior mostró que ambos tienen unidades systemd instaladas y habilitadas; Crowsnest terminó en estado `failed` y Sonar está `inactive`.

## Estado Git de componentes auxiliares\n\n- Moonraker: `v0.11.0-11-g73e8d79`, commit `73e8d797660c157ba5740820bef4238c5537e731`, rama `master` alineada con `origin/master`, pero con `moonraker/components/mmu_server.py` y `moonraker/components/timelapse.py` sin seguimiento.\n- Mainsail config: `v1.2.1-1-gff3869a`, commit `ff3869a621db17ce3ef660adbbd3fa321995ac42`, limpio y alineado.\n- Crowsnest: `v4.2.0-1-gcf936da`, commit `cf936dabdcf6a3d1eb0138d8eea9044745b40db6`, limpio y alineado.\n- KlipperScreen: `v0.4.8-60-gc198419f`, commit `c198419fc4ee55380e9a2c1c6b5011d83feed531`, limpio y alineado.\n\nNo se han actualizado estos componentes. El estado de Git por sí solo no confirma que una versión sea adecuada para la configuración actual.\n\n## Estado API

La consulta a `http://127.0.0.1:7125/printer/info` devolvió:
- `state: ready`
- `software_version: v0.13.0-699-gc707dd192-dirty`

## Cómo consultar versiones Git localmente

Estos comandos son de lectura:

```bash
for d in ~/klipper ~/moonraker ~/mainsail-config ~/crowsnest ~/KlipperScreen; do
    if [ -d "$d/.git" ]; then
        echo "===== $d ====="
        git -C "$d" describe --always --tags
        git -C "$d" log -1 --format='%H %cs %s'
        git -C "$d" status --short --branch
    fi
done
```

La ruta y el nombre de los directorios pueden variar según el instalador.
