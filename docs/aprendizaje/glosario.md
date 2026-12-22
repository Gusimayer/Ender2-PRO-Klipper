# Glosario técnico — palabras que encontrarás en la impresora

[Inicio](../../README.md) · [Índice general](../README.md) · [Ruta de aprendizaje](README.md) · [Arquitectura](../architecture/README.md)

Las palabras técnicas pueden parecer difíciles al principio. Aquí tienes una explicación breve y relacionada con esta impresora. No hace falta aprenderlas todas de memoria: vuelve a este documento cuando encuentres una palabra nueva.

| Término | Qué significa en palabras sencillas |
|---|---|
| **AArch64 / ARM64** | Arquitectura de procesador utilizada por el CB1. Describe el tipo de instrucciones que entiende su CPU. |
| **API** | Forma ordenada para que dos programas se pidan información o acciones. Moonraker ofrece una API a Mainsail. |
| **Armbian** | Sistema operativo basado en Linux preparado para ordenadores de placa única, como el CB1. |
| **Backup** | Copia de seguridad de archivos o configuraciones para poder recuperarlos. |
| **Binario** | Archivo que contiene código preparado para ejecutarse en un procesador o microcontrolador. |
| **Bookworm** | Nombre en clave de Debian 12, la base Debian de esta instalación. |
| **CB1** | Ordenador de placa única BIGTREETECH que ejecuta Linux y los programas principales de la impresora. |
| **Checksum / SHA256** | Huella matemática de un archivo. Permite comparar si dos archivos tienen exactamente el mismo contenido. |
| **Commit** | Identificador de un estado concreto del código en Git. Sirve para saber exactamente qué versión se está usando. |
| **CPU** | Unidad central de procesamiento. Ejecuta las instrucciones de los programas. |
| **Debian** | Distribución GNU/Linux sobre la que se basa el Armbian de esta máquina. |
| **Device Tree** | Información que ayuda al kernel Linux a conocer el hardware de la placa y cómo están conectados sus dispositivos. |
| **DFU** | Modo de actualización de firmware de ciertos microcontroladores mediante USB. |
| **Driver** | Puede referirse al software que permite usar un dispositivo o, en impresoras 3D, al circuito que controla un motor paso a paso. Hay que mirar el contexto. |
| **Firmware** | Programa de bajo nivel que se ejecuta en un dispositivo electrónico. La Manta tiene su propio firmware Klipper. |
| **G-code** | Lenguaje de instrucciones que describe movimientos, temperaturas y otras acciones de una impresora 3D. |
| **GPIO** | Entradas y salidas digitales que permiten a un ordenador o microcontrolador comunicarse con otros circuitos. |
| **Host** | En Klipper, el programa principal que se ejecuta en Linux y coordina las MCU. |
| **Kernel** | Núcleo del sistema operativo Linux. Administra CPU, memoria y dispositivos. |
| **Klipper Host** | Aplicación que interpreta G-code, planifica movimientos y coordina las MCU. |
| **Kconfig / menuconfig** | Sistema de opciones que permite seleccionar qué hardware y características tendrá un firmware antes de compilarlo. |
| **MCU** | Microcontroller Unit: un microcontrolador, pequeño ordenador especializado en controlar tareas electrónicas. |
| **Mainsail** | Panel web desde el que se observa y maneja la impresora. |
| **Manifest / manifiesto** | Archivo de texto que registra datos de una compilación, como el commit, la configuración, la fecha y el hash del artefacto. |
| **Moonraker** | Servicio que proporciona una API para conectar Mainsail y otras herramientas con Klipper. |
| **Proceso** | Programa que está ejecutándose en el sistema operativo. |
| **READY** | Estado en el que Klipper ha terminado de iniciar y está listo para aceptar órdenes. |
| **Rollback** | Volver a una versión anterior cuando una actualización nueva no funciona. |
| **SBC** | Single Board Computer: ordenador completo construido en una sola placa, como el CB1. |
| **SCHED_FIFO** | Política de planificación de tiempo real de Linux utilizada por Klipper para ciertas tareas sensibles al tiempo. |
| **Servicio (systemd)** | Programa que Linux puede iniciar, detener y vigilar automáticamente. |
| **STM32G0B1** | Microcontrolador instalado en la Manta E3EZ que ejecuta el firmware de la MCU principal. |
| **Terminal / shell** | Interfaz de texto para escribir órdenes al sistema operativo. |
| **USB serie** | Forma de comunicación que permite intercambiar datos mediante USB como si fuera un puerto serie. |
| **Worktree** | Copia de trabajo Git separada. El proyecto la utiliza para compilar firmware sin modificar el Klipper Host activo. |

## No confundas estos conceptos

### Klipper Host y firmware MCU

El Host se ejecuta como programa en Linux, dentro del CB1. El firmware STM32 se ejecuta en el microcontrolador de la Manta. Son partes distintas de Klipper y tienen que comunicarse correctamente.

### Mainsail y Moonraker

Mainsail es lo que ves en el navegador. Moonraker es el servicio/API que conecta la interfaz con Klipper. Cerrar el navegador no apaga Klipper.

### Compilar y flashear

- **Compilar:** convertir el código y la configuración en un archivo de firmware.
- **Flashear:** escribir ese archivo en la memoria del dispositivo para que lo utilice.

Una compilación correcta no significa que el firmware ya esté instalado.

### Servicio activo y estado READY

Un servicio puede aparecer como active y aun así la impresora no estar lista. READY requiere que Klipper haya iniciado correctamente y que las conexiones necesarias estén funcionando.

## Cómo aprender una palabra nueva

1. Busca el término en este glosario.
2. Localiza el componente en [la arquitectura](../architecture/README.md).
3. Busca cómo se utiliza en [el inventario](../hardware/inventario-sistema.md).
4. Antes de ejecutar un comando relacionado, comprueba si es de solo lectura o si cambia el sistema.

[← Ruta de aprendizaje](README.md) · [↑ Índice general](../README.md) · [Inicio](../../README.md)
