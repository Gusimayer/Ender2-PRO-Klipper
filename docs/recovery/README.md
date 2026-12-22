# Diagnóstico y recuperación

[Inicio](../../README.md) · [Índice](../README.md) · [Arquitectura](../architecture/README.md) · [Actualizador MCU](../maintenance/actualizador.md) · [Backups](../maintenance/seguridad-backups.md)

Esta página reúne los principios para recuperar la comunicación y volver a un estado conocido. No es una invitación a repetir un flasheo o borrar archivos ante cualquier error.

## 1. Antes de intervenir

1. Detén cualquier impresión y deja que la máquina se enfríe si procede.
2. Conserva el mensaje completo, el log y la fase del actualizador.
3. No apagues el CB1 mientras un instalador esté sustituyendo el ejecutable.
4. No repitas DFU a ciegas ni desconectes cables USB durante la programación.
5. No borres backups, binarios previous, worktrees ni logs.
6. Comprueba si Klipper está READY, shutdown o desconectado antes de cambiar nada.

Comprobaciones no destructivas:

~~~bash
systemctl is-active klipper klipper-mcu moonraker
systemctl --no-pager --full status klipper klipper-mcu moonraker
curl -s http://127.0.0.1:7125/printer/info
cat ~/klipper-firmware/update-state/phase
~~~

## 2. Si Klipper no está READY

Diferencia entre:
- Klipper Host no arranca.
- Moonraker no puede conectar con Klipper.
- La MCU STM32G0B1 no aparece por USB.
- La MCU Linux CB1 no arranca.
- Mainsail no conecta con Moonraker.

No son el mismo fallo. Empieza por el estado y journal del servicio afectado:

~~~bash
sudo journalctl -u klipper -b --no-pager -n 120
sudo journalctl -u klipper-mcu -b --no-pager -n 120
sudo journalctl -u moonraker -b --no-pager -n 120
~~~

Revisa antes de compartir los logs: pueden contener rutas privadas, nombres de usuario, direcciones IP, tokens o URL.

## 3. Manta: recuperación tras un resultado DFU ambiguo

El actualizador puede quedar en fase MANTA_DFU_FLASHING si no puede demostrar la recuperación. No vuelvas a flashear automáticamente.

El procedimiento especial de recuperación de estado solo se permite cuando el log demuestra:
- escritura en la dirección configurada 0x08002000;
- Download done;
- File downloaded successfully;
- Manta reenumerada por USB;
- Moonraker READY e impresora inactiva.

Si se cumplen las evidencias y la fase guardada es MANTA_DFU_FLASHING, usa el comando indicado por el propio actualizador:

~~~bash
bash scripts/update_system.sh --recover-manta-dfu /ruta/al/log-dfu.log
~~~

La operación valida la evidencia y avanza el estado; no vuelve a escribir firmware. Para cualquier otro fallo DFU, conserva el log y revisa el método de recuperación específico antes de continuar.

## 4. CB1: rollback del ejecutable MCU Linux

El instalador de CB1 conserva el ejecutable anterior como:

~~~text
/usr/local/bin/klipper_mcu.previous-FECHA-HORA
~~~

Si la sustitución falla dentro del instalador, este intenta restaurar automáticamente el binario anterior, volver a iniciar klipper-mcu y klipper y comprobar READY. No borres el archivo previous tras una actualización.

En caso de que la recuperación automática no se complete, no improvises con cp ni cambies permisos al azar: conserva el nombre exacto del binario anterior y el log, detén la operación y verifica hashes, propietario, permisos y estado de ambos servicios antes de restaurar manualmente.

## 5. Problema de SCHED_FIFO / RT

En esta instalación, CONFIG_RT_GROUP_SCHED=y y klipper-mcu necesita que kernel.sched_rt_runtime_us permanezca en -1. Si aparece:

~~~text
Got error -1 in sched_setscheduler: (1)Operation not permitted
~~~

comprueba primero la configuración del kernel, el valor activo y el archivo persistente. No cambies el ajuste RT a un valor distinto sin una prueba planificada. Consulta [arquitectura: tiempo real](../architecture/README.md#tiempo-real-por-qué-existe-el-ajuste-rt).

## 6. Copias de seguridad

Hay dos niveles:
- Backup privado de directorios de usuario, configuraciones y repositorios locales.
- Backup privilegiado de sistema, configuración del sistema y archivos de arranque que el script puede recopilar.

Ambos scripts generan SHA256 y verifican el archivo creado; copia los dos archivos y sus checksums fuera del CB1. Consulta [copias de seguridad](../maintenance/seguridad-backups.md).

## 7. Después de recuperar

Comprueba en este orden:
1. servicios klipper-mcu y klipper activos;
2. Moonraker responde y muestra READY;
3. Mainsail conecta;
4. ambas MCU están conectadas;
5. temperaturas y sensores son razonables;
6. homing, movimientos, calentadores y ventiladores se prueban de forma supervisada.

Una recuperación de software no demuestra por sí sola que la máquina esté mecánicamente segura para imprimir.
