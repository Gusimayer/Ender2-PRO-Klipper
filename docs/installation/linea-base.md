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

## Servicios activos en la captura

- `klipper.service`
- `klipper-mcu.service`
- `moonraker.service`
- `KlipperScreen.service`
- `moonraker-obico.service`

La lista no mostró Crowsnest ni Sonar entre los servicios activos. Esto no descarta que estén instalados pero detenidos.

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
