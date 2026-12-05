# Born2beRoot — guía de estudio y defensa (v3, con bonus)

Referencias: subject v5.2 (PDF) + hoja de correcciones (zip). Login: `emmmilla` → hostname `emmmilla42`, usuario `emmmilla`.
Las evaluaciones se hacen en el ordenador del estudiante evaluado (cluster 42 Madrid). El evaluador duplica el `.vdi` en otra carpeta y arranca la copia.

Regla del proyecto: **solo uso lo que entiendo y puedo explicar**. Esta guía recoge qué hace cada cambio, cómo se comprueba y qué te pueden preguntar.

## 0. Dónde se ejecuta cada comando

Cada bloque lleva una etiqueta. Ejecutar un comando en el sitio equivocado es la causa nº 1 de "no funciona".

| Etiqueta | Dónde | Cómo llegas |
|---|---|---|
| 🖥️ **CLUSTER** | Tu terminal normal del PC de 42, **fuera** de la VM | Abres la terminal |
| 🟦 **SSH** | Sesión dentro de la VM como `emmmilla` | `ssh emmmilla@localhost -p 4242` desde el cluster |
| ⬛ **CONSOLA** | La ventana de VirtualBox (tty1) | Login `emmmilla` en la propia ventana |
| 🔴 **ROOT** | Cualquiera de las dos sesiones de la VM, tras `su -` | Escribe `su -` (con guion) |

Reglas rápidas:
- `su -` con guion: con `su` a secas el PATH no incluye `/usr/sbin` y fallan `visudo`, `ufw`, etc.
- El broadcast de `monitoring.sh` (`wall`) llega a la **consola**, no a las sesiones SSH.
- Para comprobar SSH "desde fuera" (root denegado, `ssh -T ... sudo ls`) hay que estar en el **cluster**, no dentro de la VM.

## 1. Estado final y decisiones fijadas

| Concepto | Valor |
|---|---|
| SO | Debian 13.8.0 "trixie" netinst (ISO verificada con SHA256SUMS) |
| Hipervisor | VirtualBox; VM `Born2beRoot` en `~/sgoinfre/Cursus/2/Born2beRoot` |
| Disco | VDI 30 GB dinámico; tras la reinstalación con **Erase data: no** ocupa **≈3.1 GB** (la primera VM ocupaba 30 GB por el borrado aleatorio de LUKS) |
| Red | NAT con reenvío host 4242 → guest 4242 (TCP). Regla temporal 2222 → 22 solo durante la reinstalación |
| Snapshots | Ninguno (el scale exige ninguno al empezar) |
| Configuración | Hecha a mano el primer día y reproducida con `setup_b2br.sh` (ver sección 6) |
| Copias | `.vdi` maestro + backup en sgoinfre + pendrive KINGSTON, mismo `sha1` |
| Firma (sha1 del `.vdi` entregado, **versión con bonus**, 4-dic) | `9da5c4669513d921aea8cc78d9a65a53351be5f1` (en `signature.txt`). Versiones sin bonus: RC B (opción B, 2-dic) `b1c864222ef9ed2c7e82d94c37ebe81694bf24da`; RC A (opción A, 28-nov) `4bfa67ca67435ad2398d325b4cfe03d78bc7e16c` |

⚠️ **No arrancar nunca el `.vdi` maestro tras calcular la firma**: el sha1 cambia en cuanto la VM arranca. Los ensayos se hacen sobre una copia.

## 2. Paso 1 — VM en VirtualBox

Ajustes: Skip Unattended Install = sí, EFI = no (BIOS/MBR, como el ejemplo del subject), 2048 MB RAM, 2 vCPU, disco VDI 30 GB dinámico, red NAT, ISO en la unidad óptica.

Preguntas de defensa:
- **¿Qué es una VM?** Emula un ordenador completo; el hipervisor reparte CPU, RAM y disco del anfitrión y el SO invitado cree que corre en hardware real.
- **¿Para qué sirven?** Aislamiento, pruebas sin riesgo, consolidación de servidores, portabilidad (el disco es un fichero), entornos reproducibles.
- **¿Tipo de hipervisor de VirtualBox?** Tipo 2 (sobre un SO anfitrión). Tipo 1: ESXi, Hyper-V (sobre el hardware).
- **VirtualBox vs UTM:** VirtualBox, multiplataforma x86; UTM, basado en QEMU/virtualización de Apple, pensado para Mac con ARM.
- **¿Por qué EFI desactivado?** Para usar BIOS/MBR, como el esquema del subject (`sda1` /boot, `sda2` de 1K, `sda5`).
- **¿Por qué disco dinámico?** Ocupa solo lo escrito, hasta 30 GB.
- **¿Por qué sin instalación desatendida?** Para controlar el particionado cifrado a mano.
- **¿Por qué importa el `.vdi`?** Su sha1 es la firma de `signature.txt` y cambia al arrancar la VM.

## 3. Paso 2 — Instalación de Debian con LVM cifrado

Instalador en modo texto ("Install", no gráfico). Inglés, España, teclado español, hostname `emmmilla42`, dominio vacío, zona horaria Madrid, usuario `emmmilla`.

Particionado manual (tabla msdos):
- `sda1` primaria 500 MB ext4 → `/boot` (fuera del cifrado: GRUB debe leerlo antes de descifrar).
- `sda2` extendida (1K, la crea el instalador) y `sda5` lógica → LUKS (`sda5_crypt`) → LVM, VG `LVMGroup`.
- LVs: root 10 GB, swap 2,3 GB, home 5 GB, var 3 GB, srv 3 GB, tmp 3 GB, var-log 4 GB (≈1,4 GB libres en el VG). Son los del bonus del subject.
- Volumen cifrado con **Erase data: no** (evita rellenar el `.vdi` con datos aleatorios).
- Software: **sin** entorno de escritorio ni servidor web. GRUB en `/dev/sda`.

Comprobaciones (⬛ CONSOLA o 🟦 SSH):
```
lsblk                                                      # esquema del bonus con LVMGroup-*
dpkg -l | grep -Ei 'xorg|xserver|wayland|gnome'            # vacío (X.org/Wayland = nota 0)
sudo aa-status | head -n 1                                 # apparmor module is loaded.
```

Preguntas de defensa:
- **¿Qué es LVM?** Capa que agrupa discos o particiones físicas (PV) en un grupo (VG) y reparte volúmenes lógicos (LV) redimensionables (`lvextend`).
- **¿Qué es LUKS y por qué va debajo del LVM?** Cifra el bloque `sda5` completo; así todos los LV quedan cifrados con una sola frase de paso.
- **¿Por qué `/boot` no está cifrado?** GRUB necesita leerlo antes de poder descifrar el resto.
- **¿Por qué `sda5` es lógica y hay un `sda2` de 1K?** `sda2` es la partición extendida contenedora; `sda5` es la primera lógica dentro de ella.
- **¿Para qué sirve la swap?** Área de intercambio en disco cuando falta RAM.
- **¿Por qué particiones separadas (`/var`, `/tmp`, `/var/log`, `/home`, `/srv`)?** Aislar el crecimiento (logs, temporales), aplicar opciones de montaje distintas y que llenar una no tumbe el sistema.
- **`apt` vs `aptitude`:** ambos gestionan paquetes `.deb`. `apt` es la interfaz de línea de comandos estándar; `aptitude` es un paquete aparte con interfaz ncurses y un resolvedor de dependencias más elaborado.
- **¿Qué es AppArmor?** Módulo de seguridad del kernel de control de acceso obligatorio (MAC) que confina programas con perfiles basados en **rutas**. SELinux usa **etiquetas** y es el equivalente en Rocky/Red Hat.
- **Debian vs Rocky:** Debian, comunidad, apt/dpkg, estable y recomendado por el subject para empezar; Rocky, compatible con RHEL, dnf/rpm, SELinux por defecto y más complejo.
- **¿Por qué no hay entorno gráfico?** Un servidor instala solo los servicios mínimos; el subject prohíbe X.org/Wayland.

## 4. Paso 3 — Configuración del sistema (manual)

Todo lo de esta sección se hace como 🔴 **ROOT** (`su -`) en 🟦 SSH o ⬛ CONSOLA, salvo donde se indique.

### 4.1 Paquetes
```
apt update && apt upgrade
apt install sudo openssh-server ufw libpam-pwquality     # vim opcional
```
- `sudo`: escalada con registro. `openssh-server`: demonio SSH. `ufw`: cortafuegos. `libpam-pwquality`: módulo PAM de calidad de contraseñas.
- `hostnamectl` o `systemctl` sin `sudo` fallan justo tras instalar con *Failed to connect to system scope bus*: D-Bus llega como dependencia de `openssh-server` y no arranca hasta el siguiente reinicio. No es un fallo.

### 4.2 Usuarios y grupos
```
addgroup user42
adduser emmmilla user42
adduser emmmilla sudo
getent group sudo user42      # sudo:x:27:emmmilla   user42:x:1001:emmmilla
```
El usuario `emmmilla` ya lo creó el instalador. `getent group` consulta la base de datos de grupos (también grupos que no estén en `/etc/group`).

### 4.3 SSH (puerto 4242, sin root)
En `/etc/ssh/sshd_config`: `Port 4242` y `PermitRootLogin no`.
```
sshd -t                        # valida la sintaxis (sin salida = OK)
systemctl restart ssh
sshd -T | grep -Ei '^(port|permitrootlogin)'     # port 4242 / permitrootlogin no
ss -tunlp | grep 4242          # sshd en 0.0.0.0:4242 y [::]:4242 (ya no en el 22)
```
Pruebas desde 🖥️ **CLUSTER**:
```
ssh emmmilla@localhost -p 4242        # entra
ssh root@localhost -p 4242            # Permission denied (aunque la contraseña sea correcta)
ssh -T emmmilla@localhost -p 4242 sudo ls    # sudo: you must have a tty to run sudo
```
- Aviso *REMOTE HOST IDENTIFICATION HAS CHANGED* si hay `known_hosts` de otras VM: `ssh-keygen -f ~/.ssh/known_hosts -R "[localhost]:4242"`. Las copias del `.vdi` conservan las claves de host.
- Los avisos `systemd-ssh-generator ... AF_VSOCK` son inofensivos en VirtualBox.
- **`ssh_config` no se toca:** es la configuración del **cliente** `ssh` de la VM (puerto por defecto al conectar *desde* la VM hacia fuera). El subject solo pide el puerto del **servidor** (`sshd_config`). Muchas guías de internet mezclan los dos ficheros.

Preguntas de defensa:
- **¿Qué es SSH?** Acceso remoto cifrado; sustituye a telnet, que envía todo en claro.
- **¿Por qué cambiar el puerto 22?** Reduce el ruido de escáneres automáticos; no es seguridad por sí solo.
- **¿Por qué prohibir root por SSH?** Obliga a entrar con un usuario normal y escalar con sudo, con registro de quién hizo qué.
- **¿`sshd_config` o `ssh_config`?** `sshd_config` es del servidor; `ssh_config` del cliente.
- **¿Cómo compruebas que escucha solo en 4242?** `ss -tunlp` y `sshd -T`.

### 4.4 UFW
```
ufw allow 4242          # abre TCP y UDP; "ufw allow 4242/tcp" sería más estricta
ufw enable              # DESPUÉS de la regla, o se corta SSH
ufw status numbered
systemctl is-enabled ufw        # enabled
```
Resultado igual al ejemplo del subject: `Status: active`, `4242 ALLOW Anywhere` y `4242 (v6) ALLOW Anywhere (v6)`.

Ensayo del scale (🔴 ROOT o con `sudo`):
```
ufw allow 8080                  # crea DOS reglas (v4 y v6)
ufw status numbered
ufw delete allow 8080           # borra las dos de una vez
```
`ufw delete <n>` borra **solo una**; si lo usas, borra de mayor a menor. Al terminar deben quedar solo las del 4242.

Preguntas de defensa:
- **¿Qué es UFW?** Interfaz sencilla para el cortafuegos del kernel (netfilter): política por defecto (bloquear entrante, permitir saliente) más reglas de excepción.
- **¿Por qué la regla antes del `enable`?** Con la política por defecto, una conexión SSH nueva queda bloqueada (la ya establecida sobrevive).
- **UFW vs firewalld:** UFW, simple y propio de Debian/Ubuntu; firewalld, con zonas y servicios, propio de Red Hat/Rocky.
- **¿Por qué `allow 8080` crea 2 reglas?** Una para IPv4 y otra para IPv6.

### 4.5 sudo (`/etc/sudoers.d/sudo_config`, permisos 0440, root:root)
```
Defaults  passwd_tries=3
Defaults  badpass_message="Wrong password. Try again."
Defaults  logfile="/var/log/sudo/sudo.log"
Defaults  log_input, log_output
Defaults  iolog_dir="/var/log/sudo"
Defaults  requiretty
Defaults  secure_path="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/snap/bin"
```
Pasos:
```
mkdir /var/log/sudo && chmod 700 /var/log/sudo       # el chmod es opcional
visudo -f /etc/sudoers.d/sudo_config
chmod 440 /etc/sudoers.d/sudo_config
visudo -cf /etc/sudoers.d/sudo_config                # parsed OK
```
El texto del `badpass_message` es libre (el subject solo pide un mensaje personalizado).

Pruebas (🟦 SSH o ⬛ CONSOLA, como `emmmilla`):
```
sudo -k
sudo ls          # fallar 3 veces DENTRO del mismo comando
```
Salida esperada: dos veces `Wrong password. Try again.` y al final `sudo: 3 incorrect password attempts`.
```
sudo ls /var/log/sudo               # 00  seq  sudo.log
sudo tail -n 3 /var/log/sudo/sudo.log
```
Ojo: tras una contraseña correcta, sudo la recuerda unos minutos; usa `sudo -k` antes de cada prueba.

Preguntas de defensa:
- **¿Qué es sudo?** Ejecutar órdenes con privilegios de otro usuario (normalmente root) sin compartir la contraseña de root, con registro y reglas finas. Ejemplo: `sudo apt update`.
- **¿Por qué un fichero en `sudoers.d` y por qué `visudo`?** Modulariza sin tocar el sudoers del paquete; `visudo` valida la sintaxis antes de guardar (cazó `padsswd_tries`). `visudo` solo sirve para ficheros sudoers, no PAM.
- **¿`logfile` vs `iolog_dir`?** `logfile` es una línea de texto por comando; `iolog_dir` guarda la sesión completa de entrada/salida (se lee con `sudoreplay`).
- **¿Para qué `requiretty` y `secure_path`?** Exigir terminal real y limitar los directorios donde sudo busca ejecutables.
- **`su` vs `su -`:** `su -` abre shell de login con el entorno de root (PATH con `/usr/sbin`).

### 4.6 Política de contraseñas
`/etc/login.defs`: `PASS_MAX_DAYS 30`, `PASS_MIN_DAYS 2`, `PASS_WARN_AGE 7` (solo para usuarios **nuevos**).
Usuarios existentes: `chage -M 30 -m 2 -W 7 root` y lo mismo con `emmmilla`; verificar con `chage -l <user>`.
`/etc/pam.d/common-password` (una sola línea de pwquality, antes de `pam_unix.so`):
```
password requisite pam_pwquality.so retry=3 minlen=10 ucredit=-1 dcredit=-1 lcredit=-1 maxrepeat=3 reject_username difok=7 enforce_for_root
```
- `minlen=10`: 10 caracteres. `ucredit/dcredit/lcredit=-1`: al menos una mayúscula, un dígito y una minúscula. `maxrepeat=3`: no más de 3 iguales seguidos. `reject_username`: no contiene el nombre de usuario. `difok=7`: al menos 7 caracteres distintos de la contraseña anterior. `enforce_for_root`: también aplica a root. `retry=3`: 3 intentos antes de rendirse.
- Se instala `libpam-pwquality` **antes** de editar (añade la línea base).
- No se usa `visudo` para este fichero (es PAM): se edita con `nano`.
- Con el mínimo de días activo, `passwd` como usuario da *You must wait longer*. Opciones: `chage -m 0 <user>` temporal y restaurar con `-m 2`, o cambiar la contraseña como root con `passwd <user>` (root no está sujeto al mínimo ni a `difok`, porque no conoce la antigua).
- Tras configurar, hay que **cambiar las contraseñas de root y de `emmmilla`** (el subject lo exige).

Preguntas de defensa:
- **Ventajas:** dificulta adivinar o la fuerza bruta, limita la ventana de exposición (rotación a 30 días), evita volver a la antigua (mínimo 2 días y `difok`), impide contraseñas triviales.
- **Inconvenientes:** los usuarios las apuntan o eligen patrones previsibles; más coste de soporte por olvidos; el mínimo de 2 días impide cambiarla enseguida si se compromete; la rotación forzada ya no se recomienda (NIST 800-63B prioriza longitud y comprobación contra filtraciones).
- **¿Dónde se configura?** Caducidad: `login.defs` (usuarios nuevos) y `chage` (existentes). Calidad: `pam_pwquality` vía `common-password`.
- **¿Por qué hay que usar `chage` si ya está en `login.defs`?** `login.defs` solo se aplica al crear usuarios.

## 5. Paso 4 — monitoring.sh y cron

Ubicación: `/usr/local/bin/monitoring.sh`, `chmod 755`, propietario root:root (el subject no fija la ruta; cualquiera sirve mientras se mantenga tras reiniciar). Se edita como 🔴 ROOT.

Script final (bash), **opción A** (solo `wall`; la **opción B**, que además llega a las sesiones SSH, está en «Enviar a todas las terminales»):
```bash
#!/bin/bash

# ARCHITECTURE
arch=$(uname -a)

# CPU PHYSICAL (distinct physical ids) AND VIRTUAL (processors)
cpuf=$(grep "physical id" /proc/cpuinfo | sort -u | wc -l)
cpuv=$(grep -c "^processor" /proc/cpuinfo)

# RAM (in MB)
ram_total=$(free --mega | awk '$1 == "Mem:" {print $2}')
ram_use=$(free --mega | awk '$1 == "Mem:" {print $3}')
ram_percent=$(free --mega | awk '$1 == "Mem:" {printf("%.2f"), $3/$2*100}')

# DISK (all real block devices; tmpfs/udev are excluded by anchoring "^/dev/")
disk_total=$(df -m | grep "^/dev/" | awk '{t += $2} END {printf("%.1fGb"), t/1024}')
disk_use=$(df -m | grep "^/dev/" | awk '{u += $3} END {print u}')
disk_percent=$(df -m | grep "^/dev/" | awk '{u += $3; t += $2} END {printf("%d"), u/t*100}')

# CPU LOAD (100 - idle, 1-second sample)
cpul=$(vmstat 1 2 | tail -1 | awk '{printf("%.1f"), 100 - $15}')

# LAST BOOT
lb=$(who -b | awk '$1 == "system" {print $3 " " $4}')

# LVM USE
if [ "$(lsblk | grep -c "lvm")" -gt 0 ]; then
	lvmu="yes"
else
	lvmu="no"
fi

# TCP CONNECTIONS
tcpc=$(ss -ta | grep -c "ESTAB")

# USERS LOGGED IN (distinct users)
ulog=$(who | awk '{print $1}' | sort -u | wc -l)

# NETWORK
ipa=$(hostname -I | awk '{print $1}')
mac=$(ip link | grep "link/ether" | awk '{print $2}')

# SUDO COMMANDS
cmnd=$(grep -c "COMMAND" /var/log/sudo/sudo.log)

wall "#Architecture: $arch
#Physical CPU: $cpuf
#vCPU: $cpuv
#Memory Usage: $ram_use/${ram_total}MB ($ram_percent%)
#Disk Usage: $disk_use/$disk_total ($disk_percent%)
#CPU load: $cpul%
#Last boot: $lb
#LVM use: $lvmu
#TCP Connections: $tcpc ESTABLISHED
#User log: $ulog
#Network: IP $ipa ($mac)
#Sudo: $cmnd cmd"
```
Salida verificada (formato idéntico al ejemplo del subject), p. ej. tras la reinstalación: `#Physical CPU: 1`, `#vCPU: 2`, `#Memory Usage: 244/2069MB (11.79%)`, `#Disk Usage: 1083/25.6Gb (4%)`, `#LVM use: yes`, `#TCP Connections: 1 ESTABLISHED`, `#User log: 1`, `#Network: IP 10.0.2.15 (08:00:27:...)`, `#Sudo: 31 cmd`.

### Explicación línea a línea
- `#!/bin/bash`: shebang; el sistema ejecuta el fichero con bash (el subject lo exige). Por eso cron lo lanza directamente y no con `sh` (en Debian `sh` es dash).
- `uname -a`: nombre del kernel, hostname, versión, fecha de compilación y arquitectura. Es `#Architecture`.
- `grep "physical id" /proc/cpuinfo | sort -u | wc -l`: `/proc/cpuinfo` lista cada procesador lógico con su `physical id` (zócalo). `sort -u` elimina repetidos y `wc -l` cuenta: da 1 aunque haya 2 vCPU (sin `sort -u` contaría 2).
- `grep -c "^processor" /proc/cpuinfo`: cuenta las líneas que empiezan por `processor`: procesadores lógicos (vCPU). El `^` evita falsos positivos.
- `free --mega`: memoria en MB. `awk '$1 == "Mem:"'` selecciona la fila de RAM; `$2` es el total y `$3` lo usado. El porcentaje es usado/total×100 con 2 decimales (`%.2f`).
- `df -m | grep "^/dev/"`: `df -m` muestra sistemas de ficheros en MB; `^/dev/` conserva los que empiezan por `/dev/` (discos y volúmenes LVM) y descarta `tmpfs`/`udev`. Sin el `^` se colaba `tmpfs ... /dev/shm` y falseaba el total.
- `awk '{t += $2} END {printf("%.1fGb"), t/1024}'`: acumula la columna 2 (tamaño) de todas las filas y, al terminar (`END`), la pasa a GB con un decimal. `u += $3` acumula lo usado. El porcentaje es `u/t*100` entero (`%d`).
- `vmstat 1 2 | tail -1 | awk '{printf("%.1f"), 100 - $15}'`: `vmstat 1 2` toma 2 muestras separadas 1 s (la primera es la media desde el arranque; la útil es la segunda); `tail -1` se queda con la última; la columna 15 es el % de CPU **libre** (`id`), así que la carga es `100 - idle`.
- `who -b | awk '$1 == "system" {print $3 " " $4}'`: `who -b` da la hora del último arranque (`system boot 2026-11-28 22:07`); `awk` imprime fecha y hora.
- `lsblk | grep -c "lvm"` y el `if`: cuenta las líneas de tipo `lvm`. Si hay alguna (`-gt 0`), LVM está en uso: `yes`.
- `ss -ta | grep -c "ESTAB"`: `ss -ta` lista sockets TCP; cuenta los ESTABLISHED (tu sesión SSH cuenta 1).
- `who | awk '{print $1}' | sort -u | wc -l`: primer campo de `who` (usuario), sin repetidos y contados. Cuenta usuarios distintos, no sesiones.
- `hostname -I | awk '{print $1}'`: todas las IP del equipo; se queda con la primera (sin espacio final).
- `ip link | grep "link/ether" | awk '{print $2}'`: la línea `link/ether` contiene la MAC en el campo 2.
- `grep -c "COMMAND" /var/log/sudo/sudo.log`: cada comando ejecutado con sudo deja una entrada con `COMMAND=`. Se lee de este fichero (persistente) y no del journal (volátil en Debian).
- `wall "..."`: envía el mensaje (varias líneas entre comillas) a todos los terminales de usuarios conectados. Como root muestra el banner *Broadcast message from root@...* (opcional según el subject).

### Enviar a todas las terminales: opción A y opción B

**Qué pide el subject y qué pide la hoja.** Subject: mostrar la información «on all terminals» al arrancar y cada 10 minutos, y mirar `wall`; el banner es opcional y no deben salir errores. Su ejemplo es `Broadcast message from root@wil (tty1)`, es decir, la consola. Hoja de correcciones: no menciona SSH ni «terminales»; pide explicar el código, qué es cron, cómo se programa, ponerlo cada minuto y pararlo sin tocar el script con un último reinicio.

**El problema en Debian 13 (verificado el 1-dic en Debian 13.8: util-linux 2.41.5-0+deb13u1, systemd 257.13-1~deb13u1, openssh-server 1:10.0p1-7+deb13u4).** Con la consola y una sesión SSH normal abiertas, `echo prueba | wall` como root solo aparece en `tty1`. `loginctl list-sessions` muestra la sesión de la consola con `tty1` y la de SSH con la columna TTY vacía (`-`), y `wall` solo reparte a las sesiones que logind registra con TTY. Además, desde util-linux 2.39.3-11 Debian ya no instala `wall` como setgid tty (changelog: *No longer install wall, write setgid tty*), por lo que un `wall` de usuario normal recibe *Permission denied* en las `pts` de otros. Con root (cron) no hay error de permisos: simplemente se omite la sesión SSH.

| | Opción A | Opción B (la que se presenta) |
|---|---|---|
| Qué hace | Solo `wall "$msg"` | `wall` + un bucle que escribe en las `/dev/pts/N` que `wall` no alcanza |
| Llega a | Consola (tty1) | Consola y sesiones SSH |
| Letra del subject | Sí (usa `wall`) | Sí (usa `wall`) y cumple el propósito («all terminals») |
| Riesgo en la defensa | Un evaluador puede decir «no sale en SSH» | Es más código que explicar; una duplicación si `loginctl` no estuviera disponible y `wall` ya cubriera esa `pts` (no ocurre en esta VM) |

Ficheros: `claude/monitoring_A_wall.sh` y `claude/monitoring_B_all_terminals.sh` (script completo, mismo contenido salvo el final). Se instalan con `install -m 755 -o root -g root <fichero> /usr/local/bin/monitoring.sh`.

Bloque final de la opción B (sustituye al `wall "..."` de la A):
```bash
msg="#Architecture: $arch
#Physical CPU: $cpuf
...
#Sudo: $cmnd cmd"

# SEND TO ALL TERMINALS
wall "$msg"

banner="Broadcast message from root@$(hostname) ($(date '+%a %b %e %H:%M:%S %Y')):"
for t in /dev/pts/[0-9]*; do
	[ -c "$t" ] || continue
	loginctl list-sessions --no-legend 2>/dev/null | grep -qw "${t#/dev/}" && continue
	{ printf '\n%s\n\n%s\n\n' "$banner" "$msg"; } 2>/dev/null > "$t"
done
```
Explicación línea a línea:
- `msg="..."`: guarda el texto en una variable para usarlo dos veces (antes iba directamente dentro de `wall`).
- `wall "$msg"`: igual que en A. Cubre la consola y cualquier sesión que logind registre con TTY.
- `banner=...`: cabecera parecida a la de `wall` para las sesiones SSH. El subject dice que el banner es opcional.
- `for t in /dev/pts/[0-9]*`: recorre las terminales virtuales abiertas (`/dev/pts/0`, `/dev/pts/1`…). `[0-9]*` deja fuera `ptmx`, que no es una terminal.
- `[ -c "$t" ] || continue`: solo dispositivos de carácter. Evita también el caso de que el patrón no encuentre ninguna `pts` (entonces `$t` sería el texto literal del patrón).
- `loginctl list-sessions --no-legend 2>/dev/null | grep -qw "${t#/dev/}" && continue`: `${t#/dev/}` quita el prefijo y deja `pts/0`. Si logind lista esa TTY, `wall` ya la ha cubierto y se salta (evita duplicados). `-q` silencia el `grep`, `-w` busca la palabra completa y `2>/dev/null` oculta cualquier error de `loginctl` (el subject exige que no salgan errores).
- `{ printf ...; } 2>/dev/null > "$t"`: escribe banner y mensaje en esa terminal. Con la redirección de errores *antes* de la de salida, si no se pudiera abrir la `pts` el error también queda oculto.

Cómo presentarlo (si el evaluador pregunta «¿por qué más que `wall`?»): «El script usa `wall`, como pide el subject. En Debian 13 `wall` no ve las sesiones SSH, porque logind las registra sin TTY (se ve con `loginctl list-sessions`). El bucle cubre solo esas terminales, para cumplir el requisito de mostrarlo en todas». Puedes enseñar `loginctl list-sessions` y cambiar entre A y B con `install` para demostrarlo. El hilo de Slack con otros cadets que han visto lo mismo puede mencionarse como contexto.

Preguntas de defensa:
- **¿Por qué `wall` no llega a SSH en Debian 13?** logind registra las sesiones SSH sin TTY y `wall` consulta logind (ya no existe `/run/utmp`). Además `wall` dejó de ser setgid tty.
- **¿Por qué hay duplicados con un enfoque ingenuo?** Si escribes a todas las `pts` sin comprobar cuáles ve `wall`, las sesiones que `wall` ya cubre reciben el mensaje dos veces. Por eso se comprueba con `loginctl`.
- **¿Por qué `2>/dev/null`?** Para que no salgan errores (p. ej. `loginctl` no disponible justo al arrancar).
- **¿Qué es `/dev/pts`?** Pseudo-terminales: cada sesión SSH (o terminal gráfica) abre una.
- **¿Se puede dejar solo `wall`?** Sí (opción A): cumple la letra del subject y la hoja; no llega a SSH.

### Cron
Crontab de root (🔴 ROOT, `crontab -e`; el script lee `/var/log/sudo`, con permiso 700):
```
@reboot /usr/local/bin/monitoring.sh
*/10 * * * * /usr/local/bin/monitoring.sh
```
- `@reboot`: una vez al arrancar. `*/10` en el campo de minutos: cada 10 minutos de reloj (:00, :10, :20…), no desde el minuto de arranque. El truco con `sleep` para alinearlo al arranque es un patrón avanzado; no se ha usado.
- Se usa la ruta absoluta y sin `sh`.
- Verificar: `sudo journalctl -b -u cron | grep monitoring` (🟦 SSH o ⬛ CONSOLA).

Pruebas del scale en vivo (🔴 ROOT, `crontab -e`):
1. **Cada minuto:** cambiar `*/10` por `*`, esperar y ver el mensaje en la consola; después restaurar `*/10`.
2. **Pararlo sin tocar el script:** comentar con `#` las DOS líneas (`@reboot` y `*/10`); comentar persiste tras reiniciar (`systemctl stop cron` no, porque el servicio está habilitado).
3. **Reiniciar** (`sudo reboot`) y comprobar que no sale ningún mensaje: `sudo journalctl -b -u cron | grep monitoring` vacío; `ls -l /usr/local/bin/monitoring.sh` sin cambios (`-rwxr-xr-x root root`).
4. **Restaurar** las dos líneas y verificar con `crontab -l`.

### Nota técnica de Debian 13 (trixie)
Desde trixie no existe `/run/utmp`: `who`, `w`, `users` y `wall` dependen de las sesiones de `systemd-logind` (vía `pam_systemd`). En esta VM `wall` llega a la consola (`tty1`) y no a las sesiones SSH (en `loginctl list-sessions` la sesión SSH aparece con el TTY vacío). Con la opción A el evaluador, que trabaja en la consola, sí ve el mensaje; con la opción B también llega a las sesiones SSH.

Preguntas de defensa:
- **¿Qué es cron?** Planificador de tareas: lee tablas (crontab) con 5 campos de tiempo y un comando; hay una por usuario. `@reboot` ejecuta al arrancar.
- **¿Por qué la crontab de root?** El script lee `/var/log/sudo` (700) y hace `wall`.
- **¿Por qué no `sh script`?** Ignoraría el shebang y usaría dash; el subject pide bash.
- **¿Por qué cuentas sudo en `sudo.log` y no en el journal?** El journal es volátil en Debian y se pierde al reiniciar.
- **¿Cómo se explica "físicas" 1 y "virtuales" 2?** Un zócalo con 2 cores (`lscpu`): `physical id` aparece una vez por vCPU, por eso `sort -u`.
- **¿Por qué usuarios distintos y no sesiones?** El subject habla de "usuarios"; `who` en trixie lista también la línea `seat0`.
- **Modificación en vivo posible:** cambiar un dato o formato del script, o la cadencia en cron. Practica editar el script, probarlo y volver al original.

## 6. Paso 5 — Script de reinstalación (`setup_b2br.sh`)

Es solo tu **herramienta para ahorrar tiempo**: reproduce lo que hiciste a mano. **No va al repositorio** (solo `README.md` y `signature.txt`). En la defensa explicas los **ficheros** (`sshd_config`, `sudo_config`, `login.defs`, `common-password`, crontab y `monitoring.sh`), no el script de instalación.

Se ejecuta como 🔴 ROOT dentro de la VM: `bash /home/emmmilla/setup_b2br.sh` (llegas por SSH en el puerto temporal 2222). Variante sin instalar nada: `setup_b2br_noinstall.sh` (ver la guía de reinstalación rápida).

| Bloque | Qué hace | Equivalente manual |
|---|---|---|
| Cabecera | `set -e` aborta al primer error; comprueba que seas root (`id -u`) | — |
| 1. Paquetes | `apt-get -y install sudo openssh-server ufw libpam-pwquality cron vim` | 4.1 |
| 2. Grupos | crea `user42` si no existe (`getent ... \|\| addgroup`); `usermod -aG sudo,user42 emmmilla` | 4.2 |
| 3. SSH | `sed` sustituye las líneas `Port` y `PermitRootLogin`; `sshd -t`; reinicia ssh | 4.3 |
| 4. UFW | `ufw allow 4242`; `ufw --force enable` (omite la pregunta y/n) | 4.4 |
| 5. sudo | escribe un fichero temporal con las 6 directivas, lo valida con `visudo -cf` y lo instala con `install -m 440` | 4.5 |
| 6. Contraseñas | `sed` sobre `login.defs`, `chage` a root y emmmilla, `sed` sobre la línea de pwquality | 4.6 |
| 7. Monitoring | heredoc a `/usr/local/bin/monitoring.sh` y `chmod 755` | 5 |
| 8. Cron | `printf ... \| crontab -` carga las dos líneas en la crontab de root | 5 |
| Verificación | muestra grupos, `sshd -T`, ufw, sudoers, `PASS_*`, pwquality, `chage`, monitoring y crontab | — |

Puntos que podrías tener que defender:
- `sed -i -E 's/^#?Port .*/Port 4242/'`: en la línea que empieza por `Port` (comentada con `#` o no), la sustituye entera por `Port 4242`. `-i` edita el fichero en sitio; `-E` activa expresiones regulares extendidas.
- `<<'SUDO'` (comillas simples en el delimitador): el contenido del heredoc se escribe literal, sin expandir `$` ni comillas.
- `install -o root -g root -m 440 origen destino`: copia y fija propietario y permisos en un paso (evita un instante con permisos incorrectos).
- `crontab -`: carga la tabla desde la entrada estándar, sustituyendo la anterior de root.
- `set -e` + `sshd -t` antes del reinicio: si la configuración de SSH está mal, el script se detiene sin reiniciar el servicio.
- **No cambia contraseñas**: tras el script hay que hacer `passwd root` y `passwd emmmilla` a mano, ya con la política activa.
- Si falta algo tras la reinstalación, revisa la verificación final y la sección 4 de la guía rápida.

## 7. Paso 6 — Entrega: copias, firma, README y repositorio

**Copias y firma** (con la VM apagada, desde 🖥️ **CLUSTER**):
```
SRC=~/sgoinfre/Cursus/2/Born2beRoot/Born2beRoot.vdi
du -h "$SRC"                                                   # ≈3.1 GB
cp "$SRC" /media/emmmilla/KINGSTON/Born2beRoot-final.vdi
mkdir -p ~/sgoinfre/Cursus/2/backups
cp "$SRC" ~/sgoinfre/Cursus/2/backups/Born2beRoot-final.vdi
sync
sha1sum "$SRC" /media/emmmilla/KINGSTON/Born2beRoot-final.vdi ~/sgoinfre/Cursus/2/backups/Born2beRoot-final.vdi
sha1sum "$SRC" | cut -d' ' -f1 > signature.txt                 # solo el hash
```
Hecho el 28-nov: los tres sha1 coinciden (`4bfa67ca…e78bc7e16c`). Antes de sacar el pendrive: `sync` y desmontarlo.

**Repositorio de entrega** (🖥️ CLUSTER): solo `README.md` y `signature.txt` en la raíz.
```
git ls-files                       # debe listar solo esos dos ficheros
git clone <url> /tmp/prueba && ls /tmp/prueba && rm -rf /tmp/prueba    # prueba con clone limpio
```

**README.md** (en inglés, como pide el subject): primera línea en cursiva *This project has been created as part of the 42 curriculum by emmmilla.*, secciones Description, Instructions y Resources (con el uso de IA), y las comparativas: Debian vs Rocky, AppArmor vs SELinux, UFW vs firewalld, VirtualBox vs UTM.

Preguntas de defensa:
- **¿Qué es `signature.txt`?** El sha1 del `.vdi`; el evaluador lo recalcula y lo compara.
- **¿Por qué cambia el sha1 al arrancar?** La VM escribe en el disco virtual (logs, journal, sistema de ficheros).
- **¿Qué ocurre si arrancas el maestro tras firmar?** La firma deja de coincidir; por eso los ensayos se hacen sobre una copia.

## 8. Defensa en vivo — comandos y qué decir

Orden orientativo; la hoja de correcciones puede variar. Haz el ensayo completo sobre una **copia** del disco.

### 8.1 Arranque y revisión general
- ⬛ CONSOLA: arranca la VM, escribe la frase de paso de LUKS y haz login.
- Sin snapshots al empezar (VirtualBox → Snapshots).

```
cat /etc/os-release | head -n 3                         # Debian GNU/Linux 13 (trixie)
lsblk                                                   # particiones y LVM
dpkg -l | grep -Ei 'xorg|xserver|wayland|gnome'         # vacío: sin entorno gráfico
sudo aa-status | head -n 1                              # AppArmor cargado
sudo ufw status                                         # active, 4242 (v4 y v6); en la versión con bonus, también 80 (avísalo al evaluador)
sudo systemctl status ssh                               # active (running), puerto 4242
getent group sudo user42                                # emmmilla en ambos
sudo sshd -T | grep -Ei '^(port|permitrootlogin)'       # port 4242 / permitrootlogin no
```
Te pueden pedir explicar: qué es Debian, qué es VM, apt vs aptitude, AppArmor, y la partición (`lsblk`, LVM, cifrado).

### 8.2 Crear usuario y grupo `evaluating` (ensayo pendiente)
🟦 SSH o ⬛ CONSOLA, con `sudo`:
```
sudo addgroup evaluating
sudo adduser <nuevo>                  # contraseña que cumpla la política (la rechaza si no)
sudo adduser <nuevo> evaluating
getent group evaluating
id <nuevo>
sudo chage -l <nuevo>                 # Minimum 2 / Maximum 30 / warning 7 (vienen de login.defs)
# verificado el 29-nov: Last change Nov 29, Expires Dec 29 (30 días), Minimum 2, Maximum 30, warning 7
```
Prueba del rechazo de contraseñas (antes de borrar), con `sudo` (root también está sujeto a la política):
```
sudo passwd <nuevo>                   # una contraseña débil (corta, sin mayúscula...) → "BAD PASSWORD: ..." y tras 3 intentos "Have exhausted maximum number of retries"
```
Limpieza al terminar (para dejar la VM como estaba):
```
sudo userdel -r <nuevo>               # borra usuario, su grupo privado y su home (no necesita perl)
sudo delgroup evaluating
getent passwd <nuevo>; getent group evaluating; ls /home     # sin rastro
```
`deluser --remove-home` falla en esta instalación (*you need to install the `perl' package*): no instales perl solo para esto; `userdel -r` hace lo mismo.
Qué decir: el usuario nuevo hereda `PASS_*` de `login.defs`; la contraseña pasa por `pam_pwquality`; explica la política (sección 4.6) y sus ventajas e inconvenientes.

### 8.3 Cambiar el hostname y restaurarlo (ensayo pendiente)
🟦 SSH o ⬛ CONSOLA, con `sudo`:
```
hostname                              # emmmilla42
sudo nano /etc/hostname               # nuevo nombre (p. ej. emmmilla43)
sudo nano /etc/hosts                  # cambia también la línea 127.0.1.1
sudo reboot
hostname                              # el nombre nuevo
```
Después, restaura `emmmilla42` en los **dos** ficheros y reinicia otra vez. Alternativa: `sudo hostnamectl set-hostname <nombre>` escribe `/etc/hostname`, pero `/etc/hosts` hay que editarlo igualmente.

Verificado el 29-nov:
- Con solo `/etc/hostname` cambiado, tras reiniciar el prompt muestra el nombre nuevo, pero `sudo` avisa `unable to resolve host <nombre>: Temporary failure in name resolution`: `/etc/hosts` debe llevar el mismo nombre en `127.0.1.1`.
- `sudo reboot`, `sudo shutdown -r now` y `sudo systemctl reboot` son equivalentes; como root basta `reboot`.
- El nombre nuevo solo se aplica al reiniciar (se lee de `/etc/hostname` al arrancar).
- Un solo reinicio puede probar a la vez el hostname restaurado y el cron comentado (ver 8.7).

### 8.4 UFW (ensayo del scale)
```
sudo ufw allow 8080
sudo ufw status numbered
sudo ufw delete allow 8080            # quita las dos reglas (v4 y v6)
sudo ufw status
```

### 8.5 sudo y logs
```
sudo -k; sudo ls                      # 3 fallos seguidos → "Wrong password. Try again." ×2 + "3 incorrect password attempts"
sudo ls /var/log/sudo
sudo tail -n 5 /var/log/sudo/sudo.log
```

### 8.6 SSH
🖥️ CLUSTER: `ssh emmmilla@localhost -p 4242` entra; `ssh root@localhost -p 4242` da *Permission denied*.
Si el 4242 del host no entrega la conexión (`kex_exchange_identification`), usa otro puerto del host con `VBoxManage controlvm <vm> natpf1` (ver sección 10); el SSH de la VM sigue en el 4242.

### 8.7 monitoring y cron
- ⬛ CONSOLA: `sudo /usr/local/bin/monitoring.sh` y comprueba el formato.
- 🔴 ROOT: `crontab -e` → `*/10` a `*` para ver el mensaje cada minuto; comentar las dos líneas para pararlo; `sudo reboot` para comprobar que no vuelve a salir; restaurar.
- Te pueden pedir modificar algo del script (otro dato, otro formato) y volver al original.
- Prueba de la opción B (⬛ CONSOLA + 🖥️ dos sesiones SSH abiertas): `bash check_monitoring.sh` (como root) o `/usr/local/bin/monitoring.sh`; el mensaje de 12 líneas debe salir **una vez** en la consola y **una vez** en cada ventana SSH, sin errores. Con la opción A solo sale en la consola.
- Orden válido de la prueba de parar el cron: (1) comentar las DOS líneas y comprobar con `crontab -l`; (2) reiniciar; (3) tras el arranque, `sudo journalctl -b -u cron | grep monitoring` vacío y sin broadcast en la consola al pasar un múltiplo de 10 minutos; (4) restaurar y esperar al siguiente múltiplo. Una línea de `journalctl` de un arranque anterior con el cron activo no cuenta.
- `journalctl -b -u cron | grep monitoring`: `-b` limita a este arranque, `-u cron` al servicio cron, `grep` deja las líneas que contienen `monitoring` (cada ejecución del script).

## 9. Preguntas rápidas de repaso

| Pregunta | Respuesta breve |
|---|---|
| ¿Por qué Debian? | Estable, comunidad grande, `apt`; más sencillo que Rocky para empezar |
| ¿Cómo se actualiza? | `apt update && apt upgrade` |
| ¿Qué hay en `sudoers.d`? | `sudo_config` con 6 directivas; se edita con `visudo` |
| ¿Dónde están los logs de sudo? | `/var/log/sudo/sudo.log` y la sesión completa en `/var/log/sudo/` |
| ¿Qué puerto usa SSH y por qué no root? | 4242; root no entra: se entra como usuario y se escala con sudo |
| ¿Qué abre UFW? | Solo 4242 (v4 y v6) |
| ¿Quién puede usar sudo? | Miembros del grupo `sudo` (`emmmilla`) |
| ¿Qué hace `chage -l`? | Muestra caducidad y avisos de contraseña de un usuario |
| ¿Por qué `/boot` fuera de LUKS? | GRUB debe leerlo antes de descifrar |
| ¿Por qué el script no va en el repo? | Es herramienta personal; el subject pide solo `README.md` y `signature.txt` |
| ¿Qué cambia la política de contraseñas? | Longitud, mayúscula, minúscula, dígito, repeticiones, nombre de usuario, `difok` y caducidad |

## 10. Problemas ya vividos y su solución

| Síntoma | Causa | Solución |
|---|---|---|
| `visudo`/`ufw`: command not found | `su` sin guion (PATH sin `/usr/sbin`) | `su -` |
| *Failed to connect to system scope bus* | D-Bus aún no arrancado tras instalar | `sudo systemctl ...` o reiniciar |
| SSH se corta al activar UFW | `ufw enable` sin regla 4242 | `ufw allow 4242` antes del `enable` |
| `ufw delete <n>` deja una regla | solo borra una (v4 o v6) | `ufw delete allow <puerto>` |
| `passwd` → *You must wait longer* | mínimo de 2 días activo | root con `passwd <user>`, o `chage -m 0` temporal |
| Aviso `REMOTE HOST IDENTIFICATION HAS CHANGED` | `known_hosts` de otra VM | `ssh-keygen -f ~/.ssh/known_hosts -R "[localhost]:4242"` |
| `wall` no sale por SSH | en trixie solo llega a sesiones con TTY/logind | probar en la consola |
| `@reboot` no ejecuta nada | ruta no absoluta o con `sh` | `/usr/local/bin/monitoring.sh` sin `sh` |
| Prueba de 3 fallos de sudo "sin mensaje" | acertaste la contraseña o sudo la tenía en caché | `sudo -k; sudo ls` y fallar los 3 prompts del mismo comando |
| `.vdi` de 30 GB | "Erase data: yes" en la partición cifrada | repetir con **Erase data: no** |
| Contraseña escrita en el prompt `login:` | despiste al teclear | si era real, cámbiala |
| `deluser --remove-home`: *you need to install the `perl' package* | `deluser` con esas opciones usa perl, que no está instalado | `sudo userdel -r <usuario>` (sin perl); `delgroup` para el grupo |
| Comandos de `sudo addgroup/adduser` dan *Sorry, try again* | Se ejecutaron en el cluster (prompt `c2r6s5`), no en la VM (`emmmilla42`) | Entrar a la VM y comprobar el prompt antes de ejecutar |
| Al arrancar la copia sale el instalador de Debian | La ISO quedó conectada en el asistente | Quitarla en Settings → Storage; Hard Disk primero en el orden de arranque |
| Error de UUID al registrar el `.vdi` copiado | El maestro ya está registrado con ese UUID | `VBoxManage internalcommands sethduuid` solo sobre la copia |
| `kex_exchange_identification: Connection closed by remote host` | El puerto 4242 del host no entrega a la VM | Revisar la regla con `VBoxManage showvminfo`; alternativa: `VBoxManage controlvm <vm> natpf1 "ssh,tcp,127.0.0.1,4243,10.0.2.15,4242"` y `ssh -p 4243` |
| `VBoxManage: command not found` | Se ejecutó dentro de la VM | VirtualBox solo existe en el cluster |
| `sha1sum` del pendrive "coincide" sin haber releído el disco | Lectura desde la caché de RAM | `sync`, desmontar y montar de nuevo antes de calcular el sha1 |

## 11. Estado y pendiente (histórico del 29-nov)

> **Actualización 5-dic:** todo lo de esta sección está hecho. Se entregó la versión con bonus (firma `9da5c466…`) y la primera evaluación fue excelente. El estado vigente está en `claude/born2beroot-estado-y-plan.md`; el bonus, en la sección 12.


**Verificado en la copia `Ensayo`:** revisión inicial (lsblk, sin entorno gráfico, AppArmor, UFW 4242, `ssh` activo, grupos, `sshd -T`), SSH desde el cluster (root denegado, `ssh -T ... sudo ls` exige tty), monitoring por consola y por cron `*/10`, usuario y grupo `evaluating` (`chage -l` 2/30/7; limpieza con `userdel -r`), sudo con 3 fallos y mensaje personalizado.

**Pendiente de ensayar** (lo retoma `claude/born2beroot-estado-y-plan.md`):
- **Monitoring opción B** (mensaje en todas las terminales): probarla en una copia (`Ensayo`), aplicarla al maestro y **rehacer copias y `signature.txt`** (ver `claude/born2beroot-estado-y-plan.md`).
- Decisión tomada el 1-dic: presentar la opción B y tener la A como alternativa.
- 2-dic: opción B instalada en la RC B y validada en consola + 2 SSH, con cron cada 10 min y cada minuto; firma nueva `b1c86422…`.
- Hostname restaurado a `emmmilla42` y cron comentado tras UN reinicio; comprobar `hostname` y journal vacío; restaurar el cron.
- UFW: `allow 8080` y `delete allow 8080`.
- Cron cada minuto (`*` en vez de `*/10`).
- Rechazo de contraseña débil con `sudo passwd <usuario>`.
- Medir con `time` la copia y el `sha1sum`, y validar el pendrive tras desmontar y montar.
- `README.md` y `signature.txt` en el repositorio (`git ls-files`, clone limpio).
- Bonus solo si lo obligatorio es perfecto (2-3 h; cambia el `.vdi` y obliga a rehacer copias y firma).

## 12. Bonus — WordPress + servicio libre (fail2ban)

El bonus se hizo sobre una copia (`Born2beBonus`) de la RC B. Solo se evalúa si lo obligatorio es perfecto. Cambia el `.vdi`, por eso la firma entregada es la del bonus.

### 12.1 Qué hay instalado y por qué

| Pieza | Qué hace | Detalle |
|---|---|---|
| **lighttpd** | Servidor web ligero | Sirve `/var/www/html` en el puerto 80 (v4 y v6) |
| **PHP por FastCGI** | Ejecuta el código PHP de WordPress | `php-cgi` + módulos `fastcgi` y `fastcgi-php` (`lighty-enable-mod`); extensiones `php-mysql` y `php-xml` |
| **MariaDB 11.8** | Base de datos de WordPress | Escucha **solo en 127.0.0.1:3306** (no accesible desde fuera); `mariadb-secure-installation`; base `bonus` y usuario con privilegios **solo sobre esa base** |
| **WordPress** | Gestor de contenidos | En `/var/www/html`, propietario `www-data`; `wp-config.php` con permisos 640 |
| **UFW** | Cortafuegos | `ufw allow 80` además del 4242 |
| **VirtualBox** | Acceso desde el cluster | Reenvío NAT 8080→80: `http://localhost:8080` |
| **fail2ban 1.1.0** | Servicio de libre elección | Banea IPs con intentos fallidos de SSH |

Pila: lighttpd (web) + PHP (lenguaje) + MariaDB (datos) = un «LLMP/LEMP» con lighttpd en lugar de Nginx.

### 12.2 fail2ban: configuración y por qué

`/etc/fail2ban/jail.local` (anula a `jail.conf`; no se edita `jail.conf` porque un `apt upgrade` lo puede sobrescribir). Directivas relevantes de la jail `sshd`: `enabled = true`, `port = 4242`, `maxretry = 3`, `findtime = 10m`, `bantime = 2m`, `ignoreip` con `10.0.2.2`.

- **Cómo funciona:** lee el registro de `sshd` (backend `journal`, porque en trixie no hay `auth.log`), cuenta los fallos por IP y, si hay 3 dentro de 10 minutos, crea una regla de firewall que bloquea esa IP 2 minutos.
- **`ignoreip 10.0.2.2`:** es la IP de tu PC vista desde la VM (NAT de VirtualBox). Protege las pruebas del evaluador (`ssh root@localhost -p 4242` con fallos): sin ella, los fallos de root desde su PC banearían su propia conexión.
- **`ignoreself`:** por defecto fail2ban ignora las IP de la propia VM. Para demostrar un baneo desde dentro de la VM hay que desactivarlo en caliente: `sudo fail2ban-client set sshd ignoreself false` (solo hasta reiniciar).
- El filtro ya reconoce `sshd-session` (OpenSSH 10). Una hipótesis inicial de que no lo reconocía era falsa: `fail2ban-regex` lo desmintió; la causa era `ignoreself`.

### 12.3 Comprobaciones en vivo

⬛ CONSOLA:
```
systemctl is-active lighttpd mariadb fail2ban              # active ×3
sudo ss -tlnp | grep -E ':80|:3306|:4242'                  # lighttpd :80, mariadb 127.0.0.1:3306, sshd :4242
sudo fail2ban-client status sshd                           # jail activa
sudo fail2ban-client set sshd ignoreself false
ssh -p 4242 prueba@10.0.2.15                               # fallar 3 contraseñas: el ssh se queda colgado = baneo
sudo fail2ban-client status sshd                           # Currently banned: 1 (10.0.2.15)
sudo fail2ban-client set sshd unbanip 10.0.2.15            # o esperar los 2 min de bantime
```
🖥️ CLUSTER (navegador): `http://localhost:8080` (web) y `http://localhost:8080/wp-admin` (panel con el admin).

### 12.4 Preguntas de defensa del bonus

| Pregunta | Respuesta breve |
|---|---|
| ¿Qué es un servidor web? ¿Por qué lighttpd? | Atiende peticiones HTTP y devuelve páginas. lighttpd es ligero y consume poca RAM, adecuado para una VM de 2 GB |
| ¿Qué es FastCGI? | Protocolo por el que el servidor web delega la ejecución de PHP en un proceso aparte (`php-cgi`) y recibe el resultado |
| ¿Por qué MariaDB solo en 127.0.0.1? | Solo WordPress, que está en la misma máquina, necesita acceder; abrirla al exterior ampliaría la superficie de ataque |
| ¿Por qué un usuario de base de datos propio con privilegios solo sobre `bonus`? | Mínimo privilegio: si WordPress se compromete, no se toca el resto de bases |
| ¿Por qué `wp-config.php` con 640 y propietario `www-data`? | Contiene la contraseña de la base de datos: solo lo lee el servicio web, no otros usuarios |
| ¿Para qué `mariadb-secure-installation`? | Quita usuarios anónimos, la base de prueba y el acceso remoto de root |
| ¿Por qué se abre el puerto 80 si el subject pide solo el 4242? | Es la parte del bonus: WordPress necesita HTTP. En la parte obligatoria solo está el 4242; el 80 está documentado en el README |
| ¿Qué hace fail2ban y por qué lo elegiste? | Banea IPs tras fallos repetidos de SSH. Es sencillo de demostrar y refuerza el SSH del subject |
| ¿Qué es `ignoreip` y por qué `10.0.2.2`? | Lista blanca de IPs que nunca se banean; `10.0.2.2` es el PC anfitrión visto desde la VM por NAT, así que protege las pruebas del evaluador |
| ¿Qué es `ignoreself` y por qué lo desactivaste? | Opción que hace que fail2ban ignore las IPs de la propia máquina; se desactiva en caliente solo para demostrar un baneo desde la VM |
| ¿Dónde está la configuración de fail2ban? | `/etc/fail2ban/jail.local` (anula `jail.conf`) |
| ¿Por qué el bonus cambió la firma? | El bonus se hizo sobre una copia que se arrancó y se modificó, y el sha1 depende del contenido del `.vdi`; se rehízo la firma con el `.vdi` final |

### 12.5 Problemas vividos con el bonus

| Síntoma | Causa y solución |
|---|---|
| `mysql_secure_installation: command not found` | En MariaDB 11.8 se llama `mariadb-secure-installation` |
| SQL sin efecto o `ERROR 1044` | Faltaban `;`/comillas en la sentencia, o el `GRANT` iba a otro usuario. Rehacer con la sentencia completa para el usuario correcto |
| fail2ban no arranca y dice que no encuentra el socket | Se pegó texto de un comando (`sudo nano ...`) dentro de `jail.local`; error de parseo. Quitar la línea |
| Los tests de fail2ban a 10.0.2.15 no banean | `ignoreself` activo por defecto: `sudo fail2ban-client set sshd ignoreself false` |
| Error de RSS en el panel de WordPress tras instalar `php-xml` | Caché del panel; no requerido por el subject |
| Copiar o calcular el sha1 de un `.vdi` tarda ~10 min | `~/sgoinfre` es NFS compartido. Leer del pendrive y copiar a `/tmp` (≈28 s) |
