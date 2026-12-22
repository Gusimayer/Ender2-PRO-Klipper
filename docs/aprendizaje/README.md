# Ruta de aprendizaje — descubre cómo funciona tu impresora

[Inicio](../../README.md) · [Índice general](../README.md) · [Arquitectura](../architecture/README.md) · [Glosario](glosario.md)

¡Bienvenido al laboratorio! Esta impresora no es solo una máquina que fabrica piezas: dentro tiene un pequeño ordenador, Linux, programas, servicios, placas electrónicas y firmware que trabajan juntos.

No hace falta saber electrónica ni programación para empezar. La idea es avanzar poco a poco: primero observar, después comprender y, cuando tengas experiencia, aprender a mantenerla.

## Cómo usar esta guía

Cada etapa propone qué descubrir, dónde encontrarlo en esta impresora, una prueba de observación y algunas preguntas para comprobar lo aprendido. No memorices los comandos: intenta entender qué información te enseñan.

## Antes de empezar: reglas del laboratorio

Esta impresora combina electricidad, piezas móviles, superficies muy calientes y software que puede dejarla fuera de servicio si se modifica incorrectamente.

**Verde — explorar leyendo.** Los comandos de observación de esta guía consultan información. No instalan, actualizan ni flashean nada.

**Amarillo — hacerlo acompañado.** Abrir la carcasa, identificar conectores, mover ejes, hacer homing, calentar el hotend o la cama, cambiar configuraciones y realizar pruebas mecánicas debe hacerse con una persona adulta que conozca la máquina. Los ejes pueden moverse inesperadamente y el hotend y la cama pueden causar quemaduras.

**Rojo — no hacerlo por cuenta propia.** No manipules cableado ni placas con la impresora conectada a la corriente. No abras ni toques la zona de alimentación de red. No introduzcas herramientas en conectores, no desconectes cables durante una impresión o actualización y no ejecutes por tu cuenta comandos con sudo, instalaciones del sistema, borrado de archivos, flasheos o actualizaciones de firmware.

> Cuando no entiendas qué hace un comando, no lo ejecutes. Pregunta primero. Tener acceso a una función no significa que sea seguro utilizarla sin preparación.

---

## Etapa 1 — Conoce las piezas principales

### Qué vas a descubrir

La máquina tiene dos protagonistas electrónicos:

- **CB1:** el pequeño ordenador que ejecuta Linux y los programas.
- **Manta E3EZ:** la placa de control que conecta la electrónica con los motores, sensores y otros elementos de la impresora.

En la Manta vive el microcontrolador **STM32G0B1**, que ejecuta su propio firmware Klipper. El CB1 también ejecuta un programa llamado klipper-mcu, que hace de segundo endpoint MCU por software. No es un segundo chip físico.

### Una comparación sencilla

Piensa en una obra de teatro: el CB1 organiza el trabajo, Klipper Host coordina las instrucciones, la Manta ejecuta señales de control y Mainsail es el panel desde el que el operador observa y da órdenes. Es una comparación para recordar las funciones, no una descripción literal de la electrónica.

### Prueba de observación

~~~bash
uname -m
uname -r
cat /etc/os-release
~~~

El primer comando muestra la arquitectura del procesador, el segundo la versión del kernel Linux y el tercero la distribución instalada.

**Comprueba que lo has entendido:** ¿Cuál de las placas ejecuta Linux? ¿Qué microcontrolador está en la Manta? ¿Por qué la MCU Linux no es otro chip?

Consulta: [Inventario de hardware](../hardware/inventario-sistema.md).

## Etapa 2 — Descubre Linux y el kernel

Linux es el sistema operativo que se ejecuta en el CB1. El **kernel** es su núcleo: administra procesador, memoria, USB, permisos y comunicación con el hardware.

En esta impresora usamos Armbian basado en Debian 12 Bookworm, con un kernel preparado para la plataforma CB1.

### Prueba de observación

~~~bash
cat /etc/os-release
uname -r
df -h /
~~~

El último comando muestra cuánto espacio hay en el sistema de archivos raíz. No borra ni modifica datos.

**Comprueba que lo has entendido:** ¿Armbian y Klipper son el mismo programa? ¿Qué información ofrece uname -r? ¿Por qué importa que el kernel sea compatible con el CB1?

Consulta: [Línea base de software](../installation/linea-base.md).

## Etapa 3 — Entiende los programas que trabajan juntos

En el CB1 conviven varios programas. No hacen todos lo mismo:

- **Klipper Host:** interpreta G-code y calcula la planificación de movimiento.
- **Moonraker:** ofrece una API para que otras aplicaciones se comuniquen con Klipper.
- **Mainsail:** es la interfaz web que ves en el navegador.
- **klipper-mcu:** es el proceso Linux que representa la MCU del CB1.
- **systemd:** inicia, detiene y vigila muchos servicios de Linux.

### Prueba de observación

~~~bash
systemctl is-active klipper klipper-mcu moonraker
curl -s http://127.0.0.1:7125/printer/info
~~~

El primer comando muestra si los tres servicios están activos. El segundo consulta a Moonraker el estado de Klipper. Que un servicio esté activo no garantiza por sí solo que toda la impresora esté READY.

**Comprueba que lo has entendido:** ¿Mainsail controla directamente los pines de los motores? ¿Qué trabajo hace Moonraker? ¿Qué diferencia hay entre un servicio activo y la impresora READY?

Consulta: [Arquitectura y servicios del CB1](../architecture/README.md#servicios-del-cb1).

## Etapa 4 — Sigue el camino de una orden de impresión

Un archivo G-code contiene instrucciones para la impresora. Cuando pulsas imprimir en Mainsail, la solicitud pasa por varias capas:

1. Mainsail envía la solicitud a Moonraker.
2. Moonraker se comunica con Klipper Host.
3. Klipper Host interpreta el G-code y calcula los movimientos.
4. Envía instrucciones temporizadas a las MCU que correspondan.
5. La electrónica ejecuta las señales y recoge información de los sensores.
6. El estado vuelve a través de Klipper y Moonraker hasta Mainsail.

**Reto:** dibuja el recorrido de una orden desde el navegador hasta la Manta. Después dibuja el camino de vuelta de una lectura de temperatura.

Consulta: [Diagrama de arquitectura](../architecture/README.md#1-vista-general).

## Etapa 5 — Descubre qué es el firmware

El firmware es el programa que se ejecuta en un microcontrolador o dispositivo. La Manta tiene firmware compilado para STM32G0B1. El CB1 tiene un ejecutable Linux que implementa el endpoint MCU de Klipper.

El firmware no es lo mismo que Klipper Host. El Host es el coordinador que se ejecuta en Linux; los firmware MCU son las piezas que se ejecutan en los controladores.

### Prueba de observación

~~~bash
git -C ~/klipper describe --always --tags
git -C ~/klipper rev-parse --short HEAD
ls -l ~/klipper-firmware/profiles
find ~/klipper-firmware/artifacts -maxdepth 2 -name manifest.txt -print
~~~

Estos comandos muestran la versión y el commit de Klipper y localizan los perfiles y manifiestos de compilación. Solo consultan nombres y datos; no construyen ni instalan firmware.

**Comprueba que lo has entendido:** ¿Qué diferencia hay entre compilar un firmware e instalarlo? ¿Por qué se compilan los dos perfiles por separado? ¿Por qué se usa el mismo commit de Klipper Host?

Consulta: [Perfiles MCU](../hardware/manta-e3ez-perfiles.md).

## Etapa 6 — Descubre las copias de seguridad

Un backup es una copia que permite recuperar información si algo sale mal. El proyecto tiene una copia de los directorios de usuario y otra copia privilegiada para determinados archivos del sistema.

Un checksum SHA256 es una huella calculada a partir de los bytes de un archivo. Si el archivo cambia, normalmente su huella también cambia. Sirve para detectar daños o diferencias, pero no demuestra por sí solo que una copia se pueda restaurar correctamente.

**Comprueba que lo has entendido:** ¿Por qué guardamos el backup fuera del CB1? ¿Qué diferencia hay entre verificar un SHA256 y probar una restauración? ¿Por qué un backup puede contener información privada?

Consulta: [Backups e integridad](../maintenance/seguridad-backups.md).

## Etapa 7 — Aprende a actualizar sin mezclar componentes

Hay actualizaciones diferentes:

- Klipper Host, Moonraker y Mainsail se mantienen desde sus mecanismos de actualización de aplicaciones.
- Las MCU Manta y CB1 se mantienen con el actualizador de firmware de este repositorio.
- Armbian, Debian, kernel y Device Tree son otra capa y no deben mezclarse con una actualización de firmware MCU.

Después de cambiar Klipper Host, el proyecto comprueba y compila las MCU para el commit correspondiente. El proceso exige backups, validaciones y confirmaciones antes de escribir.

**Comprueba que lo has entendido:** ¿Una actualización de Mainsail obliga a flashear la Manta? ¿Qué actualiza exactamente update_system.sh? ¿Por qué el modo por fases permite revisar cada paso?

Lee primero:
- [Actualización manual desde Mainsail](../maintenance/actualizacion-manual.md).
- [Actualizador supervisado de firmware](../maintenance/actualizador.md).
- [Política de actualizaciones](../maintenance/actualizaciones.md).

No realices una actualización como ejercicio de aprendizaje. La operación real debe hacerse con supervisión adulta y siguiendo la guía completa.

## Tu pequeño proyecto de investigación

Cuando hayas recorrido las etapas, intenta responder sin mirar la guía:

1. ¿Qué sucede desde que pulsas Imprimir hasta que el motor se mueve?
2. ¿Qué diferencia hay entre una aplicación, un servicio, un kernel y un firmware?
3. ¿Qué tres servicios principales se ejecutan en el CB1?
4. ¿Cómo sabe el actualizador qué versión de Klipper debe utilizar para compilar?
5. ¿Qué comprobarías antes de investigar un error de comunicación?

No pasa nada si no sabes alguna respuesta. Vuelve al apartado correspondiente, busca las pistas y construye tu propia explicación. Aprender a investigar es parte del trabajo de un técnico.

## Sigue aprendiendo

- [Glosario técnico](glosario.md)
- [Arquitectura completa](../architecture/README.md)
- [Inventario de hardware](../hardware/inventario-sistema.md)
- [Índice general](../README.md)
- [Inicio del proyecto](../../README.md)
