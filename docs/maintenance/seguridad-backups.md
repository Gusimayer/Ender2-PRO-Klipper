# Seguridad y copias de seguridad

## Antes de cambiar el sistema

Crear una copia privada y externa al CB1 que incluya como mínimo:
- `~/printer_data/` completo;
- repositorio `~/klipper/` completo, incluidos archivos no versionados y ocultos;
- `~/moonraker/` y archivos de configuración de Moonraker;
- `/usr/local/bin/klipper_mcu`;
- unidades systemd relacionadas con Klipper;
- configuraciones relevantes de Armbian, red y arranque, según proceda.

Los archivos de configuración pueden contener claves API, contraseñas, SSID, tokens, identificadores y datos personales. Los backups deben ser privados y no deben subirse al repositorio público.

## Verificación

Un backup no se considera verificado solo porque el comando haya terminado. Comprobar:
1. integridad del archivo (por ejemplo `gzip -t` si es tar.gz);
2. listado de contenido (`tar -tzf`);
3. checksum SHA256;
4. copia fuera del CB1;
5. posibilidad de leer los archivos críticos.

Una prueba real de restauración debe hacerse en un medio o entorno separado, nunca sobrescribiendo a ciegas la instalación en producción.

## Exclusiones del repositorio

No publicar:
- `printer.cfg` real sin revisión;
- `moonraker.conf` real;
- `KlipperScreen.conf` real;
- logs;
- archivos ZIP de configuración o G-code;
- backups;
- claves API, tokens, contraseñas o certificados;
- identificadores privados de red.
