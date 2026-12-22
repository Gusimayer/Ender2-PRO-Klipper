# Actualización manual de software desde Mainsail

[Inicio](../../README.md) · [Índice](../README.md) · [Política de actualización](actualizaciones.md) · [Actualizador de firmware MCU](actualizador.md) · [Backups](seguridad-backups.md)

Esta guía explica cómo actualizar las aplicaciones de la impresora desde la interfaz Mainsail y cómo coordinar después el firmware de las MCU. No se debe confundir este mantenimiento con una actualización de Armbian o del kernel.

## 1. Qué se actualiza desde Mainsail

Abre Mainsail y entra en **Machine → Update Manager** (el nombre o ubicación puede variar ligeramente según la versión).

Allí pueden aparecer actualizaciones para componentes como:
- Klipper: aplicación Host que coordina la impresión.
- Moonraker: API que utiliza Mainsail.
- Mainsail: interfaz web.
- KlipperScreen y otros componentes auxiliares, si están integrados en Update Manager.

Actualiza solo componentes que estén realmente instalados y que quieras mantener. Lee los cambios y las recomendaciones que muestre la propia interfaz. Hazlo de uno en uno y espera a que el componente termine antes de pasar al siguiente.

**No interpretes cualquier paquete de sistema, kernel o firmware de arranque como una actualización rutinaria de Klipper.** Armbian, Debian, kernel, Device Tree y U-Boot pertenecen a otra capa y requieren una revisión independiente.

## 2. Preparación

Antes de una actualización importante:
1. Deja la impresora sin impresión ni pausa activa.
2. Comprueba que Mainsail muestra Ready.
3. Desde SSH, entra en el repositorio y ejecuta los backups:

~~~bash
cd ~/Ender2-PRO-Klipper
bash scripts/backup.sh
sudo bash scripts/backup_system.sh
~~~

4. Copia los archivos y sus SHA256 fuera del CB1.
5. Conserva cualquier configuración o archivo local que no esté versionado. No ejecutes git clean ni git reset para “limpiar” repositorios.

El backup de usuario y el backup de sistema pueden contener contraseñas, tokens, claves API, configuración de red y otros datos privados. No los subas a GitHub.

## 3. Actualizar Klipper Host

Desde Mainsail → Update Manager:
1. Revisa la versión disponible y el resumen del cambio.
2. Selecciona la actualización de Klipper Host.
3. Espera a que termine el proceso.
4. Reinicia Klipper desde Mainsail cuando la propia interfaz lo solicite.
5. Confirma que Mainsail vuelve a mostrar Ready.

Si Klipper no vuelve a READY, no continúes con el firmware MCU. Revisa el mensaje de error y los logs primero.

Después de que Klipper Host cambie de commit, los firmware de las MCU pueden necesitar recompilarse. No reutilices automáticamente un binario antiguo: este proyecto los compila desde el commit exacto del Host.

## 4. Actualizar Moonraker y la interfaz

Actualiza Moonraker y Mainsail por separado, según las opciones que presente Update Manager. Espera a que Mainsail recupere conexión con Moonraker.

Los servicios auxiliares (KlipperScreen, Obico, Crowsnest, Sonar, timelapse u otros) solo se actualizan si están instalados y realmente se utilizan. No habilites un servicio solo porque aparece en una lista.

## 5. Actualizar después las dos MCU

Cuando Klipper Host esté actualizado y estable, utiliza el actualizador del proyecto:

~~~bash
cd ~/Ender2-PRO-Klipper
bash scripts/update_system.sh --check-platform
bash scripts/update_system.sh --check
bash scripts/update_system.sh --update-all
~~~

El actualizador crea sus propios backups, migra los perfiles MCU al commit activo, compila los dos firmware y solicita confirmaciones antes de escribir. Puedes usar --update en lugar de --update-all para avanzar de una fase en cada ejecución y revisar cada resultado.

No ejecutes al mismo tiempo el Update Manager de Mainsail y el actualizador MCU. Termina una operación, comprueba READY y después inicia la siguiente.

## 6. ¿Qué ocurre si solo actualizo Moonraker o Mainsail?

No significa automáticamente que debas flashear las MCU. Las MCU ejecutan el firmware Klipper de los microcontroladores y el proceso Linux; normalmente la necesidad de recompilar se evalúa cuando cambia Klipper Host o cuando el propio sistema informa de incompatibilidad de MCU.

La regla de este proyecto es sencilla: después de una actualización de Klipper Host, comprueba las MCU con el actualizador y compílalas desde el commit nuevo. No flashees por rutina tras cada cambio de interfaz.

## 7. Actualización manual de firmware: modo avanzado

Para el mantenimiento habitual, utiliza el asistente. Los scripts de bajo nivel también permiten configurar/compilar cada perfil y comprobar/programar cada MCU por separado, pero saltarse el orquestador significa que tú debes asegurar manualmente:
- backups válidos y copiados fuera del CB1;
- commit Host correcto y árbol local revisado;
- perfil y manifiesto correctos;
- SHA256 del artefacto;
- impresora inactiva y alimentación estable;
- orden de servicios y comprobación READY;
- conservación de los binarios previos y logs.

Herramientas avanzadas:
- scripts/firmware_manager.sh --status
- scripts/firmware_manager.sh --build manta
- scripts/firmware_manager.sh --build cb1
- scripts/flash_manta_dfu.sh --check /ruta/al/binario
- scripts/flash_manta_dfu.sh --flash /ruta/al/binario
- scripts/install_cb1_mcu.sh /ruta/al/klipper-mcu-cb1 (requiere sudo)

No las utilices como atajo ni ejecutes comandos de flasheo sin revisar su ayuda, manifiesto y hash. El instalador CB1 tiene validaciones y rollback transaccional; el flasheador Manta exige comprobaciones de dispositivo y estado. El procedimiento completo y su control de fases están en [actualizador MCU](actualizador.md).

## 8. Verificación final

Tras actualizar, revisa:
- Mainsail muestra Ready.
- No aparecen errores de comunicación MCU.
- Temperaturas, sensores, finales de carrera y sonda responden.
- Homing y movimientos lentos son correctos.
- Calentadores y ventiladores responden conforme a la configuración.
- Realiza una impresión pequeña y supervisada.

Si algo no coincide, detén la prueba y consulta [Diagnóstico y recuperación](../recovery/README.md).
