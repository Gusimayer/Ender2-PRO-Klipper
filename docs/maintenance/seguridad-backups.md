# Copias de seguridad

## Backup de los árboles de usuario

El script `scripts/backup.sh` crea un archivo comprimido privado en:

```text
~/backups/ender2-pro/
```

Ejecución:

```bash
cd ~/Ender2-PRO-Klipper
bash scripts/backup.sh
```

No requiere `sudo`. Incluye los directorios de usuario existentes de Klipper, Moonraker, Mainsail y componentes auxiliares, además de `printer_data`. Se conservan los archivos no versionados del repositorio Klipper, incluidos los módulos MMU locales que aparecían en el inventario.

El script comprueba la integridad gzip, la estructura tar y genera un checksum SHA256. El archivo y el checksum quedan con permisos privados. Copia ambos fuera del CB1 una vez terminada la operación.

## Límites

Este backup no es una imagen completa del sistema: no incluye /etc, paquetes instalados, kernel, bootloader ni todos los archivos del sistema. Tampoco equivale a una prueba de restauración.

Para cambios de firmware o sistema, el repositorio incluye un backup privilegiado adicional:\n\n```bash\ncd ~/Ender2-PRO-Klipper\nsudo bash scripts/backup_system.sh\n```\n\nRequiere que existan las rutas críticas que comprueba el script. Incluye el ejecutable MCU, servicios systemd y configuración del sistema/arranque que esté disponible. No ejecutarlo como prueba sin revisar el espacio libre. No realizar flasheos ni actualizaciones importantes basándose únicamente en el backup de usuario.

## Privacidad

Los archivos de `printer_data` y la configuración de Moonraker pueden contener credenciales, claves API, tokens o datos privados. El backup debe permanecer privado y nunca incorporarse al repositorio Git público.
