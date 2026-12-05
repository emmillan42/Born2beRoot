# Born2beRoot — Reinstalación rápida desde cero (v2)

Objetivo: rehacer la VM en **~1 h** con un `.vdi` **pequeño** (≈3 GB en vez de 30 GB), para que copias y `sha1sum` tarden segundos.

**Clave del cambio:** en el particionado, el volumen cifrado con **Erase data: no**. El primer día el instalador rellenó los 30 GB con datos aleatorios y por eso el `.vdi` medía 30 GB. Con la reinstalación del 28-nov quedó en **3.1 GB**.

## Dónde se ejecuta cada comando

| Etiqueta | Dónde | Cómo llegas |
|---|---|---|
| 🖥️ **CLUSTER** | Tu terminal normal del PC de 42, **fuera** de la VM | Abres la terminal |
| 🟦 **SSH** | Sesión dentro de la VM como `emmmilla` | `ssh -p 2222 emmmilla@localhost` (instalación) o `ssh emmmilla@localhost -p 4242` (ya configurada) |
| ⬛ **CONSOLA** | La ventana de VirtualBox (tty1) | Login en la propia ventana |
| 🔴 **ROOT** | Sesión de la VM tras `su -` | `su -` (con guion) |
| 🪟 **VIRTUALBOX** | Ventanas de configuración del GUI de VirtualBox | Ajustes de la VM |

## Resumen de tiempos

| Fase | Tiempo aprox. |
|---|---|
| 0-1. Limpiar y crear la VM | 10 min |
| 2. Instalar Debian (particionado cifrado incluido) | 20-25 min |
| 3. Pasar y ejecutar el script | 5-8 min |
| 4. Pruebas rápidas y reinicio | 10 min |
| 6. Copias y firma (con `.vdi` pequeño) | 2-5 min |

---

## 0. Antes de empezar

1. 🪟 **VIRTUALBOX:** la VM antigua `Born2beRoot` → **Remove → Delete all files**. Si quieres conservarla como respaldo, crea la nueva con otro nombre o en otra carpeta.
2. 🖥️ **CLUSTER:** limpia las huellas SSH antiguas:
   ```
   ssh-keygen -f ~/.ssh/known_hosts -R "[localhost]:4242"
   ssh-keygen -f ~/.ssh/known_hosts -R "[localhost]:2222"
   ```
3. 🖥️ **CLUSTER:** ten a mano `setup_b2br.sh` (o `setup_b2br_noinstall.sh`) en tu carpeta de sgoinfre.

## 1. Crear la VM (🪟 VIRTUALBOX)

- New → Name `Born2beRoot`, folder `~/sgoinfre/Cursus/2`, ISO `debian-13.8.0-amd64-netinst.iso`, Type Debian 64-bit.
- **Skip Unattended Installation: sí.** EFI: **no**.
- 2048 MB de RAM, 2 vCPU, disco VDI de 30 GB **dinámico** (sin preasignar).
- Red: NAT → Advanced → Port Forwarding, **dos reglas TCP**:

  | Nombre | Host IP | Host Port | Guest IP | Guest Port |
  |---|---|---|---|---|
  | ssh | 127.0.0.1 | 4242 | 10.0.2.15 | 4242 |
  | tmp22 | 127.0.0.1 | 2222 | 10.0.2.15 | 22 |

  La regla `tmp22` es temporal: sirve para entrar antes de que SSH esté en el 4242. Se borra al final.

## 2. Instalar Debian (⬛ CONSOLA, instalador)

Elige **Install** (no Graphical).

| Pantalla | Valor |
|---|---|
| Language / Location / Locale | English / Spain / en_US.UTF-8 |
| Keyboard | Spanish |
| Hostname / Domain | `emmmilla42` / vacío |
| Root password | cumpliendo ya la política |
| Usuario | `emmmilla` + contraseña que cumpla la política |
| Timezone | Madrid |

**Particionado → Manual:**
1. Disco `sda` → crear tabla nueva (msdos).
2. Espacio libre → nueva partición **500 MB, Primary, Beginning**, ext4, mount `/boot`.
3. Espacio libre restante → nueva partición, todo el tamaño, **Logical**, *Use as*: **physical volume for encryption**.
   - ⚠️ En sus ajustes: **Erase data: no**. Si aun así aparece la barra de borrado, pulsa **Cancel**.
4. **Configure encrypted volumes** → Create → `/dev/sda5` → Finish → frase de paso.
5. **Configure the Logical Volume Manager** → Create volume group **`LVMGroup`** (revisa la ortografía) sobre `/dev/mapper/sda5_crypt`.
6. Create logical volume (nombre y tamaño):
   `root` 10G · `swap` 2.3G · `home` 5G · `var` 3G · `srv` 3G · `tmp` 3G · `var-log` 4G
7. Asigna a cada LV: ext4 + mount (`/`, `/home`, `/var`, `/srv`, `/tmp`, `/var/log`); en `swap`, *Use as: swap area*.
8. Revisa el resumen → *Finish partitioning* → **Yes** (con Tab).

**Resto:**
- Mirror: Spain → `deb.debian.org`, proxy vacío. Popularity contest: No.
- **Software selection:** desmarca todo lo gráfico y **no** marques *web server*. Marcar o no **SSH server** depende del camino que elijas en la sección 3 (camino 1: marcarlo; camino 2: no marcar nada).
- GRUB en `/dev/sda`.

## 3. Pasar y ejecutar el script

Hay **dos caminos**. Los dos terminan con la misma VM; solo cambia qué marcas en el instalador de Debian y quién instala los paquetes.

| | **Camino 1: el script instala** (sección 3) | **Camino 2: tú instalas** (sección 3-bis) |
|---|---|---|
| *Software selection* en el instalador de Debian | Marcas **SSH server** (*standard system utilities* es opcional) | **No marcas nada** |
| Script que usas | `setup_b2br.sh` | `setup_b2br_noinstall.sh` |
| `openssh-server` | Lo instala el **instalador de Debian** | Lo instalas **tú a mano** en la consola, con `apt` |
| `sudo` | Lo instala el **script** (`apt`) | Lo instalas **tú a mano** |
| `ufw` | Lo instala el **script** (`apt`) | Lo instalas **tú a mano** |
| `libpam-pwquality` | Lo instala el **script** (`apt`) | Lo instalas **tú a mano** |
| `cron` | Ya viene en la base; el script lo comprueba | Ya viene en la base; el script lo comprueba |
| `vim` (opcional) | Lo instala el script | No se instala (usas `nano`) |
| Acceso por SSH para copiar el script | Desde el primer arranque (regla temporal `tmp22`, 2222→22) | Después de instalar `openssh-server` a mano (entonces escucha en el 22 y entras por `tmp22`) |
| Qué hace el script | Instala lo que falte y **configura** | Solo **configura**; si falta un paquete, se detiene y te dice cuál |
| Duración | Más (el script ejecuta `apt`) | Menos el script, pero la instalación a mano la haces antes |

Notas:
- El instalador de Debian solo puede darte `openssh-server`. `sudo`, `ufw` y `libpam-pwquality` no los instala ninguna casilla (esto lo afirmo por conocimiento del instalador; se puede comprobar en la VM con `dpkg -s <paquete>`).
- Variante del camino 2: si marcas SSH server pero usas `noinstall`, solo instalas a mano `sudo ufw libpam-pwquality`.
- Los paquetes son necesarios por lo que pide el subject: SSH en el 4242 y sin root, UFW, sudo con reglas, política de contraseñas. Lo único que se evalúa es el estado final de la VM, no cómo llegaste a él.

Tras el reinicio, ⬛ CONSOLA: escribe la frase de paso de LUKS. Después:

🖥️ **CLUSTER** (copiar el script y entrar por el puerto temporal):
```
cd ~/sgoinfre                       # donde tengas setup_b2br.sh
scp -P 2222 setup_b2br.sh emmmilla@localhost:
ssh -p 2222 emmmilla@localhost
```
🟦 **SSH** → 🔴 **ROOT**:
```
su -
bash /home/emmmilla/setup_b2br.sh
```
El script tarda unos minutos (sobre todo por `apt`). Tu sesión del puerto 2222 sobrevive al cambio de puerto y a UFW, porque las conexiones ya establecidas se mantienen. Al final imprime un bloque de **VERIFICACIÓN**; compáralo con la sección 5.

Después, 🔴 **ROOT** (mismo terminal), **cambia las contraseñas a mano**:
```
passwd root
passwd emmmilla        # como root: no le afecta el mínimo de 2 días
exit                   # sale de root
exit                   # sale de la sesión SSH
```

🖥️ **CLUSTER**, acceso definitivo:
```
ssh emmmilla@localhost -p 4242      # debe entrar
ssh root@localhost -p 4242          # debe dar Permission denied
```
- 🪟 **VIRTUALBOX:** borra la regla **tmp22** del port forwarding.
- 🟦 **SSH:** `rm /home/emmmilla/setup_b2br.sh`.

### 3-bis. Variante sin instalación: `setup_b2br_noinstall.sh`

Esta versión **no instala nada**: solo configura. Si falta algún paquete, se detiene y te dice cuál.

1. En la instalación de Debian puedes **no marcar nada** en *Software selection* (ni SSH server ni standard system utilities); así los paquetes los instalas tú.
2. Primer arranque, ⬛ **CONSOLA**, como 🔴 root:
   ```
   su -
   apt update && apt upgrade
   apt install sudo openssh-server ufw libpam-pwquality
   ```
   (`cron` viene ya en la instalación base; el script lo comprueba igualmente).
3. Al instalarse `openssh-server`, SSH escucha en el **22**: entra por la regla temporal `tmp22` (2222→22) y sigue igual que en el apartado 3:
   - 🖥️ **CLUSTER:** `scp -P 2222 setup_b2br_noinstall.sh emmmilla@localhost:` y `ssh -p 2222 emmmilla@localhost`
   - 🟦 **SSH** → 🔴 **ROOT:** `su -` y `bash /home/emmmilla/setup_b2br_noinstall.sh`
4. Después: `passwd root`, `passwd emmmilla`, pruebas por el 4242, borrar la regla `tmp22` y el script.

Diferencias con `setup_b2br.sh`: no ejecuta `apt` (no instala `vim`; usa `nano`), comprueba los paquetes con `dpkg -s`, y verifica que la línea de `pam_pwquality` se ha modificado de verdad (si no, aborta).

## 4. Pruebas rápidas (10 min, sirven de ensayo para la defensa)

### 4.1 Contraseñas (solo si aún no las cambiaste) — 🔴 ROOT
```
su -
passwd root
passwd emmmilla
exit
```

### 4.2 Servicios activos al arrancar — 🟦 SSH o ⬛ CONSOLA
```
sudo systemctl is-enabled ufw ssh cron    # enabled ×3
```
Con `sudo` funciona aunque D-Bus aún no esté arrancado. El aviso *Failed to connect to system scope bus* sin `sudo` es normal justo tras instalar y desaparece al reiniciar.

### 4.3 Sudo: 3 fallos, logs y firewall — 🟦 SSH o ⬛ CONSOLA, como `emmmilla`
```
sudo -k
sudo ls          # falla 3 veces DENTRO del mismo comando
```
Salida esperada:
```
[sudo] password for emmmilla:
Wrong password. Try again.
[sudo] password for emmmilla:
Wrong password. Try again.
[sudo] password for emmmilla:
sudo: 3 incorrect password attempts
```
(Si aciertas la contraseña, o sudo la tiene en caché, no verás nada: usa `sudo -k` antes.)
```
sudo ls /var/log/sudo                  # 00  seq  sudo.log
sudo tail -n 3 /var/log/sudo/sudo.log
sudo ufw status numbered               # solo 4242 y 4242 (v6)
lsblk                                  # esquema del bonus con LVMGroup-*
```

### 4.4 Monitoring — ⬛ **solo en la consola de la VM**
```
sudo /usr/local/bin/monitoring.sh      # `wall` llega a tty1, no a las sesiones SSH
```
Además, cron lo lanza solo en los minutos :00, :10, :20… (el broadcast aparece en la consola).

### 4.5 SSH desde fuera — 🖥️ **CLUSTER** (no dentro de la VM)
```
ssh root@localhost -p 4242                      # Permission denied
ssh -T emmmilla@localhost -p 4242 sudo ls       # sudo: you must have a tty to run sudo
ssh emmmilla@localhost -p 4242                  # entra (sesión normal)
```
Si sale *REMOTE HOST IDENTIFICATION HAS CHANGED*: `ssh-keygen -f ~/.ssh/known_hosts -R "[localhost]:4242"`.

### 4.6 Reinicio y servicios — ⬛ CONSOLA o 🟦 SSH
```
sudo shutdown -r now
```
Tras el reinicio (frase de paso en la consola) y el login:
```
sudo aa-status | head -n 1                 # apparmor module is loaded.
sudo ufw status                            # Status: active, 4242 (v4 y v6)
systemctl is-enabled ufw ssh cron          # enabled ×3, ya sin sudo
sudo journalctl -b -u cron | grep monitoring    # al menos una ejecución de monitoring.sh
```

### 4.7 Tamaño del `.vdi` — 🖥️ **CLUSTER**, con la VM **apagada**
```
du -h ~/sgoinfre/Cursus/2/Born2beRoot/Born2beRoot.vdi    # ≈3 GB; si da ~30 GB, el borrado de datos se ejecutó
```

## 5. Qué debe mostrar la verificación del script

```
sudo:x:27:emmmilla
user42:x:1001:emmmilla
port 4242
permitrootlogin no
Status: active  →  4242 ALLOW Anywhere / 4242 (v6) ALLOW Anywhere (v6)
-r--r----- 1 root root ... /etc/sudoers.d/sudo_config
/etc/sudoers.d/sudo_config: parsed OK
PASS_MAX_DAYS 30 / PASS_MIN_DAYS 2 / PASS_WARN_AGE 7
25:password requisite pam_pwquality.so retry=3 minlen=10 ... enforce_for_root
Minimum 2 / Maximum 30 / warning 7
-rwxr-xr-x 1 root root ... /usr/local/bin/monitoring.sh
@reboot /usr/local/bin/monitoring.sh
*/10 * * * * /usr/local/bin/monitoring.sh
```
(El número de línea del `pwquality` puede variar.)

## 6. Copias y firma (con la VM apagada) — 🖥️ CLUSTER

```
SRC=~/sgoinfre/Cursus/2/Born2beRoot/Born2beRoot.vdi
PEN=/media/emmmilla/KINGSTON
ls ~/sgoinfre/Cursus/2/Born2beRoot/                 # sin carpeta Snapshots
ls /media/emmmilla/                                 # debe aparecer KINGSTON
df -h "$PEN"                                        # espacio libre > tamaño del .vdi
du -h "$SRC"                                        # ≈3 GB
time sha1sum "$SRC"                                 # tiempo del sha1 del original
time (cp "$SRC" "$PEN/Born2beRoot-final.vdi" && sync)   # tiempo REAL de la copia al pendrive
mkdir -p ~/sgoinfre/Cursus/2/backups
time cp "$SRC" ~/sgoinfre/Cursus/2/backups/Born2beRoot-final.vdi
sync
```
`time` mide lo que le pongas delante; la línea que importa es **real**. `cp` termina cuando los datos están en la caché de RAM, no en el pendrive: el `sync` espera a la escritura real.

### Validar que la copia del pendrive tiene el mismo sha1

Si haces `sha1sum` justo tras copiar, el sistema puede leer de la **caché en RAM** y no del pendrive. Fuerza una lectura nueva desmontando y montando de nuevo:
```
lsblk                                              # localiza el dispositivo (p. ej. /dev/sdc1)
sync
udisksctl unmount -b /dev/sdc1
udisksctl mount -b /dev/sdc1                       # o saca el pendrive y vuelve a conectarlo
time sha1sum "$SRC" "$PEN/Born2beRoot-final.vdi" ~/sgoinfre/Cursus/2/backups/Born2beRoot-final.vdi
[ "$(sha1sum < "$SRC")" = "$(sha1sum < "$PEN/Born2beRoot-final.vdi")" ] && echo IGUALES || echo DIFERENTES
sha1sum "$SRC" | cut -d' ' -f1 > signature.txt      # solo el hash (muévelo a la raíz del repo)
umount "$PEN"                                       # o desde el gestor de ficheros
```
- Los tres sha1 deben coincidir (el 28-nov: `4bfa67ca67435ad2398d325b4cfe03d78bc7e16c`).
- **No vuelvas a arrancar ese `.vdi`**: la firma cambiaría. Para ensayar (hostname, usuario `evaluating`, bonus) trabaja con una copia (sección 8).
- `signature.txt` va a la raíz del repositorio, junto a `README.md`; `git ls-files` debe listar solo esos dos.

## 7. Checklist final de la entrega

- [ ] VM sin snapshots, `.vdi` ≈3 GB, nunca arrancado tras firmar.
- [ ] Tres copias con el mismo sha1 (sgoinfre, backups, pendrive).
- [ ] `signature.txt` (solo hash) y `README.md` en el repositorio; `git ls-files` correcto; prueba con clone limpio.
- [ ] Ensayos en vivo hechos sobre una copia (hostname, `evaluating`, UFW 8080, cron cada minuto, comentar cron + reinicio).
- [ ] Contraseñas cambiadas con la política activa.

## 8. Simulación de la evaluación (sobre una copia)

La firma solo depende del contenido del `.vdi`. El maestro **solo se lee** (nunca se arranca); todo lo demás se hace sobre una copia.

**A. Comprobar la firma (🖥️ CLUSTER)**
```
SRC=~/sgoinfre/Cursus/2/Born2beRoot/Born2beRoot.vdi
sha1sum "$SRC"                  # debe coincidir con signature.txt
cat signature.txt
```

**B. Crear la copia (🖥️ CLUSTER)**
```
mkdir -p ~/sgoinfre/Cursus/2/Ensayo
time cp ~/sgoinfre/Cursus/2/backups/Born2beRoot-final.vdi ~/sgoinfre/Cursus/2/Ensayo/Ensayo.vdi
```

**C. Registrar la copia (🪟 VIRTUALBOX)** — con **New**, no con *Add*. *Add* registra una VM existente a partir de su `.vbox`; aquí solo tienes el `.vdi` y el `.vbox` del maestro chocaría por nombre y UUID.
1. Nombre `Ensayo`, carpeta `~/sgoinfre/Cursus/2/Ensayo`, tipo Linux / Debian (64-bit), **Skip Unattended: sí**.
2. ⚠️ **ISO Image: `<not selected>`.** A veces el asistente autocompleta la ISO de Debian y la VM arranca el instalador. Si te sale el menú *Debian GNU/Linux installer*, apaga la VM y quita la ISO en *Settings → Storage* (Remove Disk from Virtual Drive); en *System → Motherboard → Boot Order* deja **Hard Disk** primero.
3. Hardware: 2048 MB, 2 CPU, **EFI desmarcado**.
4. Disco: *Use an Existing Virtual Hard Disk File* → carpeta → *Add* → `Ensayo.vdi`.
5. Si da error de UUID ya existente, solo sobre la copia: `VBoxManage internalcommands sethduuid ~/sgoinfre/Cursus/2/Ensayo/Ensayo.vdi` (cambia el sha1 de la copia, no del maestro).
6. Red NAT → Port Forwarding: TCP `127.0.0.1:4242 → 10.0.2.15:4242`.

**D. Revisión inicial (⬛ CONSOLA)**: arranca `Ensayo`, frase de paso, login y:
```
cat /etc/os-release | head -n 3
lsblk
dpkg -l | grep -Ei 'xorg|xserver|wayland|gnome'
sudo aa-status | head -n 1
sudo ufw status
sudo systemctl status ssh
getent group sudo user42
sudo sshd -T | grep -Ei '^(port|permitrootlogin)'
```

**E. SSH desde fuera (🖥️ CLUSTER)**
```
ssh emmmilla@localhost -p 4242
ssh root@localhost -p 4242                      # Permission denied
ssh -T emmmilla@localhost -p 4242 sudo ls       # you must have a tty to run sudo
```
**Si SSH falla** (`kex_exchange_identification: Connection closed by remote host`) aunque dentro de la VM `sshd` escuche en el 4242: el puerto 4242 del **host** no está entregando la conexión (otra cosa lo tiene ocupado, o la regla no está bien puesta en `Ensayo`). Los comandos de VirtualBox van en el **cluster**, no en la VM:
```
VBoxManage showvminfo Ensayo --machinereadable | grep -i Forwarding     # ver la regla
VBoxManage list runningvms                                              # solo debe salir Ensayo
```
Opción rápida, con la VM encendida (usa otro puerto del host; el SSH de la VM sigue en el 4242):
```
VBoxManage controlvm Ensayo natpf1 delete <nombre-de-la-regla>
VBoxManage controlvm Ensayo natpf1 "ssh,tcp,127.0.0.1,4243,10.0.2.15,4242"
ssh emmmilla@localhost -p 4243                  # primera vez: yes
```
y el resto de pruebas con `-p 4243`. Si aun así falla: `ssh -v emmmilla@localhost -p 4243` y revisa las últimas líneas.
Una VM **apagada** no reserva puertos, y cambiar los settings de una VM no toca su `.vdi` (la firma depende solo del `.vdi`).

**F. Monitoring (opciones A y B):**
- **Opción A (solo `wall`):** el mensaje sale en la ⬛ CONSOLA; **no** llega a las sesiones SSH en trixie (logind las registra sin TTY).
- **Opción B (consola + SSH):** instalar `monitoring_B_all_terminals.sh`:
  1. 🖥️ **CLUSTER:** `scp -P <puerto> monitoring_B_all_terminals.sh check_monitoring.sh emmmilla@localhost:` (puerto 4242 o el de tu regla, p. ej. 4243).
  2. 🔴 **ROOT** (🟦 SSH tras `su -`): `install -m 755 -o root -g root /home/emmmilla/monitoring_B_all_terminals.sh /usr/local/bin/monitoring.sh`
  3. Pruebas con **dos sesiones SSH abiertas** y la consola: `bash /home/emmmilla/check_monitoring.sh`. El mensaje debe aparecer **una vez** en cada terminal, sin errores. Espera también al siguiente múltiplo de 10 minutos.
  4. Para volver a A: `install -m 755 -o root -g root /home/emmmilla/monitoring_A_wall.sh /usr/local/bin/monitoring.sh` (copiado antes con `scp`).
- Cada 10 minutos de reloj (:00, :10, :20…) sale solo.
- ⚠️ Cambiar `monitoring.sh` en la VM maestra modifica su `.vdi`: hay que **rehacer copias y `signature.txt`** (sección 6).

**G. Cron (🔴 ROOT, `crontab -e`):** `*/10` → `*` y ver el mensaje cada minuto → restaurar; comentar las dos líneas → `sudo reboot` → comprobar que no sale nada → restaurar y `crontab -l`.

**H. Ensayos (🟦 SSH o ⬛ CONSOLA, con `sudo`)**
```
sudo addgroup evaluating
sudo adduser prueba                 # prueba una contraseña débil: debe rechazarla
sudo adduser prueba evaluating
getent group evaluating
sudo chage -l prueba                # 2 / 30 / 7 (Expires: +30 días)
sudo passwd prueba                  # prueba una contraseña débil: "BAD PASSWORD" y, tras 3 intentos, se rinde
sudo userdel -r prueba              # borra usuario, grupo privado y home (deluser --remove-home pide perl: no está instalado)
sudo delgroup evaluating
getent passwd prueba; getent group evaluating; ls /home    # sin rastro
```
(Comprueba que el prompt es `emmmilla@emmmilla42`; con `c2r6s5` estás en el cluster y sudo no es el de la VM.)
Hostname: `sudo nano /etc/hostname`, `sudo nano /etc/hosts` (línea `127.0.1.1`), `sudo reboot`, `hostname`; luego restaura `emmmilla42` en los dos ficheros y reinicia. Si solo cambias `/etc/hostname`, `sudo` avisa *unable to resolve host*. Para ahorrar un reinicio: restaura el hostname y comenta las dos líneas del cron **antes** de reiniciar, y tras el arranque comprueba `hostname` y `sudo journalctl -b -u cron | grep monitoring` (vacío). UFW: `sudo ufw allow 8080`, `sudo ufw status numbered`, `sudo ufw delete allow 8080`. Sudo: `sudo -k; sudo ls` y fallar los 3 prompts.

**I. Cierre:** `sudo shutdown -h now`; 🪟 `Ensayo` → Remove → Delete all files; 🖥️ `sha1sum "$SRC"` otra vez (debe seguir igual) y revisar el repositorio (`git ls-files`, clone limpio).

## Qué hace el script, en una línea por bloque

| Bloque | Equivalente manual |
|---|---|
| Paquetes | `apt install sudo openssh-server ufw libpam-pwquality cron vim` |
| Grupos | `addgroup user42`, `adduser emmmilla sudo`, `adduser emmmilla user42` |
| SSH | editar `Port 4242` y `PermitRootLogin no` en `/etc/ssh/sshd_config`, `sshd -t`, reiniciar ssh |
| UFW | `ufw allow 4242`, `ufw enable` (`--force` solo omite la pregunta y/n) |
| sudo | escribir `/etc/sudoers.d/sudo_config`, validarlo con `visudo -cf`, permisos 440 (`install` copia y fija propietario y permisos en un paso) |
| Contraseñas | `PASS_*` en `login.defs`, `chage` a root y emmmilla, ampliar la línea de `pam_pwquality` en `common-password` |
| Monitoring | escribir `/usr/local/bin/monitoring.sh`, `chmod 755` |
| Cron | crontab de root con `@reboot` y `*/10` (`crontab -` la carga desde la entrada estándar) |

## Errores frecuentes

| Síntoma | Causa y solución |
|---|---|
| `visudo`/`ufw`: command not found | Usaste `su` sin guion. Usa `su -` |
| *Failed to connect to system scope bus* | D-Bus aún no arrancó. Usa `sudo systemctl ...` o reinicia |
| La prueba de 3 fallos de sudo no muestra el mensaje final | Acertaste la contraseña o sudo la tenía en caché. `sudo -k; sudo ls` y fallar los 3 prompts del mismo comando |
| `ssh root@localhost -p 4242` pide contraseña 3 veces y se desconecta | Es lo esperado: root no puede entrar por SSH |
| REMOTE HOST IDENTIFICATION HAS CHANGED | `ssh-keygen -f ~/.ssh/known_hosts -R "[localhost]:4242"` (o el 2222) |
| El `.vdi` vuelve a medir ~30 GB | Dejaste *Erase data* activo. Repite el particionado con **no** |
| No puedes conectar por 2222 | Falta la regla `tmp22` (2222→22) o SSH aún no está instalado |
| Al arrancar `Ensayo` sale el menú del instalador de Debian | La ISO quedó conectada (autocompletada en el asistente). Quítala en Settings → Storage y deja Hard Disk primero en el orden de arranque |
| Error de UUID al añadir el disco copiado | El maestro ya está registrado con el mismo UUID. `VBoxManage internalcommands sethduuid` **solo sobre la copia** |
| `kex_exchange_identification: Connection closed by remote host` | VirtualBox acepta en el puerto del host pero no entrega a la VM. Revisa la regla (`showvminfo`) y prueba otro puerto del host (4243) con `controlvm natpf1` |
| `VBoxManage: command not found` | Lo ejecutaste dentro de la VM. VirtualBox solo existe en el cluster |
| `zsh: no matches found: [v]box` | zsh interpreta `[v]` como patrón. Entre comillas (`'[v]box'`) o usa bash |
| `deluser --remove-home` → *you need to install the `perl' package* | No instales perl: usa `sudo userdel -r <usuario>` |
| `sudo adduser ...` da *Sorry, try again* (no tu mensaje) | Estás en el cluster (prompt `c2r6s5`), no en la VM |

## Avisos para la defensa

- El script es solo tu herramienta para ahorrar tiempo: **no va al repositorio**. En la defensa explicas los **ficheros** (`sshd_config`, `sudo_config`, `login.defs`, `common-password`, crontab y `monitoring.sh`), no el script de instalación.
- Lee el script línea a línea antes de usarlo: cada bloque es exactamente lo que hiciste a mano.
- `sed -i -E 's/^#?Port .*/Port 4242/'` significa: en la línea que empieza por `Port` (comentada o no), sustitúyela entera por `Port 4242`.
- El mensaje de sudo es `Wrong password. Try again.` (en inglés). Cámbialo en el script si prefieres otro.
- `/etc/ssh/ssh_config` es del **cliente**: no hay que tocarlo. El puerto del servidor se configura en `sshd_config`.

## 9. Ensayo rápido y bonus (añadido el 5-dic)

### 9.1 Ensayo rápido sin sufrir el NFS de `sgoinfre`

`~/sgoinfre` es un montaje **NFS**: copiar o calcular el sha1 de un `.vdi` de ~3,8 GB tardó ~10 min cada vez. Sustituye los pasos A y B de la sección 8 por esto (🖥️ CLUSTER); la VM de ensayo corre sobre disco **local**:
```
dd if=/media/emmmilla/KINGSTON/Born2beRoot-Bonus.vdi of=/dev/null bs=1M count=500 status=progress   # ≈460 MB/s
mkdir -p /tmp/ensayo
time cp /media/emmmilla/KINGSTON/Born2beRoot-Bonus.vdi /tmp/ensayo/Ensayo.vdi      # ≈28 s
time sha1sum /tmp/ensayo/Ensayo.vdi | cut -d' ' -f1                                # ≈28 s; debe ser la firma
cat signature.txt
```
- El pendrive es solo **origen**: nunca registres ni arranques su `.vdi` (cambiaría su sha1).
- En 🪟 VirtualBox: New, ISO `<not selected>`, Skip Unattended, 2048 MB, **2 CPU** (por defecto sale 1 y `#vCPU` mostrará 1), sin EFI, disco existente `/tmp/ensayo/Ensayo.vdi`, red NAT con reenvío 4242→4242 y 8080→80, sin snapshots.
- `/tmp` es local a esa máquina del cluster: al terminar, **Remove Only** en VirtualBox y `rm -rf /tmp/ensayo`. Tu `/home` tiene solo ~4,7 GB: no copies `.vdi` ahí.
- Diagnóstico si va lento: `df -hT ~/sgoinfre ~ /tmp` (tipo de sistema de ficheros), `uptime; free -h`, `cat /proc/pressure/io` (valores por encima de 30-40 = E/S saturada).

### 9.2 Orden del simulacro (versión corta)

Arranque (frase de LUKS) → `os-release`, `lsblk`, `dpkg` (sin entorno gráfico) → `aa-status`, `ufw status`, `systemctl status ssh`, `getent group`, `sshd -T` → SSH desde el cluster (root denegado) → sudo (3 fallos) y logs → usuario y grupo `evaluating` con prueba de contraseña débil y limpieza → UFW 8080 → hostname y cron comentado con **un solo reinicio** → monitoring (script, cron cada minuto) → bonus (sección 9.3).
(En el `dpkg ... | grep gnome` aparece `libxml2` por la descripción *GNOME XML library*: es una biblioteca, no un entorno gráfico.)

### 9.3 Bonus (WordPress + fail2ban) en la VM

El procedimiento completo, la configuración y las preguntas de defensa están en la sección 12 de `claude/born2beroot-pasos-y-guia.md`. Resumen de lo que se hizo sobre una **copia** de la RC B (`Born2beBonus`):
1. `apt install lighttpd php-cgi php-mysql php-xml mariadb-server` y `lighty-enable-mod fastcgi fastcgi-php`; reiniciar lighttpd.
2. `mariadb-secure-installation`; crear la base `bonus` y un usuario con privilegios solo sobre ella (`GRANT ... ON bonus.* TO ...;`, con `;` y comillas).
3. Descargar WordPress en `/var/www/html`, `chown -R www-data:www-data`, `wp-config.php` con los datos de la base y permisos 640.
4. `ufw allow 80`; en 🪟 VirtualBox, reenvío 8080→80; probar `http://localhost:8080`.
5. `apt install fail2ban`; `/etc/fail2ban/jail.local` con la jail `sshd` (puerto 4242, `maxretry 3`, `findtime 10m`, `bantime 2m`, `ignoreip` con `10.0.2.2`); reiniciar y comprobar con `fail2ban-client status sshd`.
6. Apagar, copiar, calcular el sha1 y rehacer `signature.txt` (sección 6): el `.vdi` cambió.
