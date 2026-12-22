# Copias de seguridad, integridad y privacidad

[Inicio](../../README.md) · [Índice](../README.md) · [Actualizador MCU](actualizador.md) · [Recuperación](../recovery/README.md)

Las copias de seguridad protegen tanto la configuración del propietario como los archivos del sistema que permiten arrancar y comunicar los dos MCU. No son intercambiables: deben crearse los dos tipos antes de una actualización importante de firmware.

## 1. Backup de los árboles de usuario

El script scripts/backup.sh crea un archivo comprimido privado en:

~~~text
~/backups/ender2-pro/
~~~

Ejecución:

~~~bash
cd ~/Ender2-PRO-Klipper
bash scripts/backup.sh
~~~

No requiere sudo. Incluye los directorios de usuario existentes de Klipper, Moonraker, Mainsail y componentes auxiliares, además de printer_data. Conserva los archivos no versionados, incluidos los módulos MMU locales identificados en el inventario.

El script comprueba la integridad gzip, la estructura tar y genera un checksum SHA256. El archivo y el checksum quedan con permisos privados.

## 2. Backup privilegiado del sistema

Para cambios de firmware o sistema, crea también el backup privilegiado:

~~~bash
cd ~/Ender2-PRO-Klipper
sudo bash scripts/backup_system.sh
~~~

Requiere que existan las rutas críticas que comprueba el script y espacio libre suficiente. Incluye el ejecutable MCU, servicios systemd y configuración del sistema/arranque que esté disponible. No es una imagen completa del disco ni sustituye una prueba de restauración.

El actualizador supervisado ejecuta ambos scripts antes de iniciar un ciclo nuevo. No continúes si alguno falla.

## 3. Copiarlos fuera del CB1

Después de crear los archivos:
1. Copia cada archivo .tar.gz y su correspondiente .sha256 a otro equipo o almacenamiento.
2. Calcula el SHA256 en ese equipo.
3. Compara el resultado con el checksum suministrado.
4. Conserva juntos el archivo, el checksum y la fecha.

Ejemplo de comprobación en Windows PowerShell:

~~~powershell
Get-FileHash .\MANTA-E3EZ-backup-AAAA.tar.gz -Algorithm SHA256
~~~

La copia externa protege frente a fallos del propio CB1 o de su unidad de almacenamiento. Un checksum verificado únicamente en el mismo CB1 no sustituye esta copia externa.

## 4. Límites y privacidad

El backup de usuario no incluye /etc, paquetes instalados, kernel, bootloader ni todos los archivos del sistema. El backup privilegiado recopila las rutas del sistema que el script conoce; tampoco equivale a una imagen completa ni a una restauración ensayada.

printer_data y la configuración de Moonraker pueden contener credenciales, claves API, tokens, nombres de red, direcciones privadas o datos personales. Los backups deben permanecer privados y nunca incorporarse al repositorio Git público.

No borres los backups anteriores, los binarios previous de la MCU Linux, los manifiestos ni los logs hasta tener varias impresiones correctas y una copia externa verificada.

## Navegación

[← Índice general](../README.md) · [↑ Inicio](../../README.md) · [Actualizador MCU](actualizador.md) · [Recuperación](../recovery/README.md)
