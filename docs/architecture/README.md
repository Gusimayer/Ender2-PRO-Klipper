# Arquitectura de la máquina — cómo funciona por dentro

[Inicio](../../README.md) · [Índice general](../README.md) · [Inventario real](../hardware/inventario-sistema.md) · [Actualizaciones](../maintenance/actualizaciones.md)

Esta página explica la función de cada pieza y el recorrido de una orden de impresión. La idea es que el propietario entienda qué hace cada componente, qué depende de qué y dónde debe mirar cuando algo falla.\n\n**¿Empiezas desde cero?** Recorre primero la [ruta de aprendizaje](../aprendizaje/README.md) y usa el [glosario](../aprendizaje/glosario.md) como diccionario.

## 1. Vista general

La impresora tiene dos partes principales: el **CB1**, que es el ordenador Linux, y la **Manta E3EZ**, que es la placa electrónica que conecta el firmware con motores, sensores y salidas de la impresora.

~~~mermaid
flowchart TB
    USER[Usuario / navegador] --> MAIN[ Mainsail · interfaz web ]
    MAIN <--> MR[ Moonraker · API ]
    MR <--> KH[ Klipper Host · Python en CB1 ]
    subgraph CB1[BIGTREETECH CB1 · Armbian / Debian]
      MR
      KH
      LMCU[klipper-mcu · MCU Linux por software]
      SYS[systemd · servicios Linux]
    end
    KH <--> |USB serie| STM[STM32G0B1 · firmware MCU]
    LMCU <--> KH
    subgraph MANTA[BIGTREETECH Manta E3EZ]
      STM
      IO[Entradas y salidas de la placa]
    end
    IO <--> HW[Motores · calentadores · termistores · ventiladores · finales de carrera]
~~~

El diagrama es funcional, no un plano de cableado. La conexión exacta de cada señal depende de los conectores usados y de los bloques activos en printer.cfg.

## 2. Las piezas y su responsabilidad

### CB1: el ordenador de la impresora

El BIGTREETECH CB1 es un ordenador de placa única ARM64. Ejecuta Armbian, basado en Debian 12 Bookworm, y alberga la parte de software de Klipper. No genera directamente cada pulso de motor desde una aplicación gráfica: ejecuta Linux, los servicios y el proceso Klipper Host, que coordinan el movimiento con el firmware MCU.

Datos verificados de esta unidad:
- Armbian 26.11.9 / Debian 12 Bookworm.
- Kernel vendor 6.6.66-vendor-sunxi64.
- Arquitectura ARM64.
- Device Tree identifica BIGTREETECH CB1.

### Manta E3EZ: la electrónica de control

La Manta E3EZ aloja la MCU STM32G0B1 y las conexiones físicas de la impresora. La MCU ejecuta el firmware Klipper compilado para ese microcontrolador. Recibe del Klipper Host las órdenes temporizadas y controla las señales de la placa: pasos y dirección de motores, lectura de entradas y sensores, y salidas de control.

La placa electrónica proporciona las interfaces de potencia y conexión; los drivers, motores, calentadores, sensores y ventiladores concretos dependen del montaje y del cableado de esta unidad. Consulta el inventario y la configuración local antes de tocar pines o conectores.

### MCU Linux del CB1: un segundo endpoint, no otra placa

Además del STM32, esta instalación ejecuta el servicio systemd klipper-mcu con el programa /usr/local/bin/klipper_mcu. Klipper lo trata como otro endpoint MCU, pero aquí no hay un segundo microcontrolador físico: es un proceso compilado para Linux/AArch64 que implementa el protocolo MCU.

Este mecanismo permite a Klipper disponer de funciones de entrada/salida del host Linux cuando la configuración las utiliza. La presencia del servicio y del firmware está confirmada; qué pines Linux se usan realmente debe comprobarse en la configuración activa.

### Klipper Host: el coordinador

Klipper Host es la aplicación Python que se ejecuta en el CB1. Lee printer.cfg y los archivos incluidos, procesa G-code y macros, calcula la planificación de movimiento y coordina las MCU. No es el firmware que reside en la Manta: Host y MCU son componentes distintos y deben ser compatibles.

Versión comprobada tras la actualización:
- Versión Git: v0.14.0-17-g9ef7a5b01.
- Commit: 9ef7a5b018ce7e5c35ea1a5f25ffe332d9bf9247.
- Moonraker había mostrado el sufijo -dirty por los módulos Happy Hare/MMU antiguos que permanecen como archivos locales sin seguimiento. Eso no equivale por sí solo a cambios en archivos versionados.

### Moonraker: el servidor y la API

Moonraker es el servicio que expone la API HTTP utilizada por Mainsail y otras herramientas. En esta máquina, el actualizador consulta la API local en 127.0.0.1:7125 para verificar el estado de Klipper (READY) y el estado de impresión. Moonraker no sustituye a Klipper Host ni programa directamente los motores.

### Mainsail: el panel de control

Mainsail es la interfaz web que se abre en el navegador. Muestra estado, temperaturas, archivos, consola, macros, gráficos y controles. Se comunica con Klipper a través de Moonraker. El panel facilita la operación, pero el cálculo de movimiento y el control temporizado ocurren en Klipper Host y en las MCU.

## 3. Qué ocurre cuando se imprime

1. El laminador genera G-code; el archivo se carga en la impresora.
2. El usuario inicia la impresión desde Mainsail.
3. Mainsail envía la solicitud a Moonraker.
4. Moonraker la entrega a Klipper Host.
5. Klipper Host interpreta el G-code, expande macros y planifica los movimientos.
6. Las órdenes temporizadas se envían a la MCU STM32G0B1 de la Manta y, cuando procede, al endpoint MCU Linux del CB1.
7. La Manta conmuta las señales y entradas/salidas conectadas: motores, calentadores, ventiladores y sensores según la configuración real.
8. Moonraker recoge el estado y Mainsail lo presenta al usuario.

Por eso es posible que Mainsail esté accesible y, sin embargo, la impresora no esté READY: la interfaz, la API, el proceso Host y las MCU son capas diferentes.

## 4. Servicios del CB1

Los servicios principales y su función:

| Servicio / componente | Función | Cómo comprobarlo |
|---|---|---|
| klipper.service | Ejecuta Klipper Host | systemctl status klipper |
| klipper-mcu.service | Ejecuta la MCU Linux | systemctl status klipper-mcu |
| moonraker.service | API para Mainsail y herramientas | systemctl status moonraker |
| Mainsail | Interfaz web; normalmente archivos servidos por el web server configurado | Abrir el panel y comprobar conexión con Moonraker |
| KlipperScreen | Interfaz local de pantalla, si está instalada | systemctl status KlipperScreen |
| moonraker-obico | Integración remota Obico, si se utiliza | systemctl status moonraker-obico |
| crowsnest | Gestión de cámaras, si se utiliza | systemctl status crowsnest |
| sonar | Servicio auxiliar; uso pendiente de confirmar | systemctl status sonar |

Tras la actualización de firmware del 21-12-2026, klipper, klipper-mcu y moonraker quedaron activos y Moonraker confirmó READY. El propietario comprobó Mainsail, sensores y funcionamiento el 22-12-2026. Los servicios auxiliares no deben considerarse activos solo porque estén instalados: el diagnóstico del 21-12-2026 registró Crowsnest en failed y Sonar inactive. Comprueba su estado actual antes de habilitarlos o repararlos.

Comprobación general:

~~~bash
systemctl is-active klipper klipper-mcu moonraker
systemctl status klipper klipper-mcu moonraker --no-pager
curl -s http://127.0.0.1:7125/printer/info
~~~

## 5. Tiempo real: por qué existe el ajuste RT

El kernel de esta instalación informa CONFIG_RT_GROUP_SCHED=y. Durante la puesta a punto, el proceso klipper-mcu no pudo activar la política de planificación SCHED_FIFO mientras el límite global RT estaba en su valor predeterminado.

La solución comprobada en esta unidad es:
- Valor activo de kernel.rt_runtime_us: -1.
- Archivo persistente: /etc/sysctl.d/10-disable-rt-group-limit.conf.
- Contenido: kernel.sched_rt_runtime_us = -1.
- El actualizador vuelve a verificar el valor activo, el archivo persistente y la disponibilidad de SCHED_FIFO antes de sustituir el ejecutable.

**Implicación de seguridad:** -1 elimina el límite global de tiempo de CPU reservado a tareas de tiempo real. Si una tarea RT se comporta mal, podría monopolizar la CPU. No retires ni cambies este ajuste sin comprender primero el requisito de klipper-mcu y sin planificar una prueba controlada.

Comprobarlo:

~~~bash
zgrep CONFIG_RT_GROUP_SCHED /proc/config.gz
cat /proc/sys/kernel/sched_rt_runtime_us
cat /etc/sysctl.d/10-disable-rt-group-limit.conf
~~~

## 6. Dónde vive la configuración

| Ruta | Contenido |
|---|---|
| ~/klipper | Código activo de Klipper Host |
| ~/printer_data/config | printer.cfg, includes y macros de la impresora |
| /usr/local/bin/klipper_mcu | Ejecutable de la MCU Linux CB1 |
| /dev/serial/by-id | Identidad persistente de la MCU STM32 conectada por USB |
| ~/klipper-firmware/profiles | Configuración de compilación independiente para cada MCU |
| ~/klipper-firmware/worktrees | Copias Git aisladas utilizadas para compilar |
| ~/klipper-firmware/artifacts | Firmware compilado, manifiestos y SHA256 |
| ~/klipper-firmware/update-state | Fase guardada del actualizador |
| ~/klipper-firmware/update-logs | Logs de flasheo y actualización |

No publiques printer.cfg ni backups completos sin revisarlos: pueden incluir tokens, direcciones privadas, nombres de red y parámetros específicos de la máquina.

## 7. Qué está confirmado y qué debe verificarse físicamente

**Confirmado:** CB1, Armbian/Debian, kernel, STM32G0B1, enlace USB, perfiles compilados y utilizados, versiones/commit de Klipper, servicios principales y ciclo de actualización completado.

**Todavía dependiente de inspección local o física:** revisión exacta de PCB Manta, modelo de drivers instalados, asignación real de cada conector/pin, termistores, sondas, sensores adicionales, límites mecánicos y periféricos auxiliares. La existencia de una sección en un archivo no demuestra que el dispositivo esté conectado.

## 8. Para continuar\n\n- [Ruta de aprendizaje](../aprendizaje/README.md)\n- [Glosario técnico](../aprendizaje/glosario.md)

- [Inventario y versiones de esta unidad](../hardware/inventario-sistema.md)
- [Configuración de los dos perfiles MCU](../hardware/manta-e3ez-perfiles.md)
- [Actualizar aplicaciones manualmente](../maintenance/actualizacion-manual.md)
- [Actualizar las MCU con el asistente](../maintenance/actualizador.md)
- [Recuperación](../recovery/README.md)
