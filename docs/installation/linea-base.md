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
- Estado upstream en la captura: 148 commits por detrás de `origin/master`.
- El `git status` no muestra cambios versionados, pero sí archivos MMU sin seguimiento.
- Moonraker devuelve `v0.13.0-699-gc707dd192-dirty`.

Archivos locales de Klipper que deben preservarse:
- `klippy/extras/mmu/`
- `klippy/extras/mmu_encoder.py`
- `klippy/extras/mmu_espooler.py`
- `klippy/extras/mmu_led_effect.py`
- `klippy/extras/mmu_leds.py`
- `klippy/extras/mmu_machine.py`
- `klippy/extras/mmu_sensors.py`
- `klippy/extras/mmu_servo.py`

No actualizar hasta:
1. respaldar íntegramente el repositorio Klipper, incluidos archivos no versionados;
2. determinar de dónde proceden los módulos MMU;
3. comprobar si la configuración activa depende de ellos;
4. revisar el diff de la actualización propuesta;
5. planificar una validación y reversión.

## Moonraker

- Versión: `v0.11.0-11-g73e8d79`.
- Commit: `73e8d797660c157ba5740820bef4238c5537e731`.
- Rama: `master`, alineada con `origin/master`.
- Archivos locales sin seguimiento:
  - `moonraker/components/mmu_server.py`
  - `moonraker/components/timelapse.py`

Estos archivos deben preservarse y estudiarse junto con la parte MMU de Klipper. No ejecutar limpieza Git ni reinstalar Moonraker mientras no se sepa si forman parte de una integración activa.

## Componentes auxiliares

| Componente | Versión / commit | Estado Git |
|---|---|---|
| Mainsail config | `v1.2.1-1-gff3869a` / `ff3869a621db17ce3ef660adbbd3fa321995ac42` | `master` alineada con `origin/master` |
| Crowsnest | `v4.2.0-1-gcf936da` / `cf936dabdcf6a3d1eb0138d8eea9044745b40db6` | `master` alineada con `origin/master` |
| KlipperScreen | `v0.4.8-60-gc198419f` / `c198419fc4ee55380e9a2c1c6b5011d83feed531` | `master` alineada con `origin/master` |

La versión de Mainsail UI identificada previamente en el log de Moonraker fue 2.20.0. El repositorio `mainsail-config` es un proyecto de configuración y no equivale al frontend Mainsail.

No se han actualizado estos componentes. El estado Git limpio no demuestra por sí solo que una versión sea la adecuada para esta máquina.

## Estado de servicios — diagnóstico 21-12-2026

| Servicio | Estado | Lectura |
|---|---|---|
| `klipper.service` | active / enabled | Servicio de impresión en ejecución |
| `klipper-mcu.service` | active / enabled | MCU Linux del CB1 en ejecución |
| `moonraker.service` | active / enabled | API en ejecución |
| `KlipperScreen.service` | active / enabled | Pantalla en ejecución |
| `moonraker-obico.service` | active / enabled | Servicio Obico en ejecución |
| `crowsnest.service` | failed / enabled | Fallo pendiente de diagnóstico |
| `sonar.service` | inactive / enabled | Confirmar si se utiliza antes de activarlo |

Moonraker devolvió `state: ready`. No se reinició ni modificó ningún servicio al realizar el diagnóstico.

Para investigar Crowsnest, recoger primero:
```bash
sudo systemctl status crowsnest --no-pager --full
sudo journalctl -u crowsnest -b --no-pager -n 100
```

No reiniciar el servicio hasta revisar el motivo del fallo. Los logs pueden contener información privada; censurar URL, usuarios, contraseñas y rutas sensibles antes de compartirlos.

Sonar aparece inactivo, aunque habilitado. Confirmar si la instalación Ender 2 Pro utiliza realmente ese componente.

## Estado API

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
