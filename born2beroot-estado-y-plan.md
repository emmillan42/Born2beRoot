# Born2beRoot — ESTADO Y PLAN (empieza por aquí)

Última actualización: 2-dic-2026, 22:30. Documento corto para retomar la sesión sin releer el historial.

## 0. Cierre del 2-dic: RC B validada y firmada

Pendiente solo: `signature.txt` + `README.md` en la raíz del repositorio, `git ls-files` (solo esos dos) y clone limpio. Lo siguiente es la decisión del 1-dic, ya aplicada.

## 0-bis. Decisión del 1-dic: monitoring en TODAS las terminales (opción B)

- Problema: el subject pide mostrar el mensaje «on all terminals» con `wall`; en Debian 13 `wall` solo llega a la consola (tty1), no a las sesiones SSH (logind las registra sin TTY; además `wall` ya no es setgid tty). Otro cadet de 42 reporta lo mismo. Detalles y pruebas en `claude/born2beroot-pasos-y-guia.md`, sección 5.
- Decisión: **presentar la opción B** (`wall` + bucle a `/dev/pts/*` que evita duplicados con `loginctl`) y tener la **opción A** (solo `wall`) como alternativa.
- Ficheros: `claude/monitoring_B_all_terminals.sh` (B), `claude/monitoring_A_wall.sh` (A), `claude/check_monitoring.sh` (comprobador, solo ensayo).
- Verificado en el sandbox (no en la VM real): reparto a una `pts` sin TTY en logind (recibe el mensaje una vez), `pts` que logind sí lista (se omite, sin duplicar), `loginctl` que falla (sin errores en stderr) y ninguna `pts` abierta (sin salida).
- ⚠️ **Pendiente de probar en la VM** y, una vez aplicada al maestro, **rehacer copias y `signature.txt`** (cambia el `.vdi`).

### Plan de pruebas de mañana (campus)
1. 🖥️ **CLUSTER** — descarga a tu carpeta `monitoring_B_all_terminals.sh`, `monitoring_A_wall.sh` y `check_monitoring.sh` desde el Project. Comprueba que el maestro sigue firmado: `time sha1sum "$SRC"` → `4bfa67ca67435ad2398d325b4cfe03d78bc7e16c`.
2. Crea una copia nueva para ensayo (guía rápida, sección 8, pasos B y C; si da error de UUID, `sethduuid` solo sobre la copia; ISO `<not selected>`; puerto del host 4242 o 4243).
3. Copia los scripts a la VM (`scp -P <puerto> ...`) e instala la **B** (guía rápida, 8.F).
4. Prueba con la consola y **dos sesiones SSH** abiertas: `bash check_monitoring.sh` → mensaje **una vez** por terminal, sin errores. Espera al siguiente múltiplo de 10 minutos para ver que cron también reparte.
5. Prueba de la **A** (instálala) para comprobar que SSH no recibe, y vuelve a la B.
6. Prueba sin ninguna sesión SSH abierta (solo consola): sin errores.
7. Pruebas del scale: cron cada minuto, comentar cron + reinicio (monitoring sin cambios en ruta/permisos), restaurar.
8. Decide con la copia validada; **aplica B al maestro** (arranca el maestro una vez, instala B, apaga), y rehaz copias y firma (guía rápida, sección 6): `time sha1sum`, `time cp`, validación del pendrive tras `sync` + desmontar/montar, `signature.txt` al repositorio.
9. Cierre: borrar la copia de ensayo; `git ls-files` y clone limpio.


## 1. Qué documento usar para qué

| Documento (en el Project) | Para qué |
|---|---|
| `claude/born2beroot-estado-y-plan.md` | Este: estado actual y plan de la próxima sesión |
| `claude/born2beroot-pasos-y-guia.md` | Guía de estudio y defensa: qué hace cada comando, el script de monitoring explicado, comandos de defensa en vivo, preguntas y respuestas, errores ya vividos |
| `claude/born2beroot-reinstalacion-rapida.md` | Rehacer la VM desde cero en ~1 h; sección 8 = simulación de la evaluación sobre una copia |
| `claude/setup_b2br.sh` | Script de configuración (instala paquetes) |
| `claude/setup_b2br_noinstall.sh` | Variante que no instala nada (comprueba que estén los paquetes) |
| `claude/monitoring_B_all_terminals.sh` | Monitoring opción B (`wall` + SSH); la que se presenta |
| `claude/monitoring_A_wall.sh` | Monitoring opción A (solo `wall`); alternativa |
| `claude/check_monitoring.sh` | Comprobador de ensayo para `monitoring.sh` (no va al repositorio) |

Leyenda de lugares (sección 0 de la guía de estudio): 🖥️ CLUSTER · 🟦 SSH · ⬛ CONSOLA · 🔴 ROOT · 🪟 VIRTUALBOX. Los docs `modulo04-*` son de otro proyecto.

## 2. Estado de las cosas

| Elemento | Estado |
|---|---|
| **RC B (versión final)** | Apagada, **no arrancar**. `.vdi` en `~/sgoinfre/Cursus/2/RC_B/RC_B.vdi` (≈3.1 GB). Monitoring opción B instalado y validado (consola + 2 SSH, cron cada 10 min y cada minuto, parada con reinicio) |
| sha1 / firma (RC B) | `b1c864222ef9ed2c7e82d94c37ebe81694bf24da` (=`signature.txt`, solo el hash). Hechos el 2-dic: los tres sha1 coinciden |
| Copias de la RC B (mismo sha1) | `~/sgoinfre/Cursus/2/backups/Born2beRoot-RCB.vdi` y `/media/emmmilla/KINGSTON/Born2beRoot-RCB.vdi` |
| RC A (respaldo, opción A) | `4bfa67ca67435ad2398d325b4cfe03d78bc7e16c`: `backups/Born2beRoot-final.vdi` y pendrive `Born2beRoot-final.vdi`. El `.vdi` de `~/sgoinfre/Cursus/2/Born2beRoot/` está modificado (`ad6f7d11…`): no vale como firmado |
| VM de ensayo | `RC_B` (la que se ha convertido en la versión final). Para más ensayos, crear una copia nueva |
| Regla de red de `Ensayo` | Puerto del host 4243 → guest 4242 (el 4242 del host no entregaba la conexión). La VM sigue con SSH en el 4242 |
| README.md y signature.txt en el repositorio | **Pendientes** (el `signature.txt` está donde lo generaste: muévelo a la raíz del repo) |
| Bonus (WordPress, etc.) | No iniciado; solo si lo obligatorio es perfecto |

## 3. Verificado hasta ahora (sobre `Ensayo`)

- Revisión inicial: `lsblk` con LVM cifrado, sin entorno gráfico, AppArmor cargado, UFW solo 4242, `ssh` activo en 4242, `emmmilla` en `sudo` y `user42`, `sshd -T` (port 4242, permitrootlogin no).
- SSH desde el cluster: root denegado; `ssh -T ... sudo ls` exige tty.
- Monitoring: broadcast en la consola con el formato del subject, lanzado por cron `*/10`.
- Usuario y grupo `evaluating`: `chage -l` 2/30/7; limpieza con `sudo userdel -r <user>` y `sudo delgroup evaluating` (`deluser --remove-home` falla: pide perl).
- Sudo: 3 fallos con `Wrong password. Try again.` y `3 incorrect password attempts`.
- Hostname: solo `/etc/hostname` → aviso `unable to resolve host`; hay que cambiar también `/etc/hosts`.

## 4. Pendiente de ensayar

1. Tras UN reinicio: `hostname` = `emmmilla42` y cron comentado → `sudo journalctl -b -u cron | grep monitoring` vacío y sin broadcast al pasar un múltiplo de 10 min; después restaurar el cron (`crontab -e`, `crontab -l`).
2. UFW: `sudo ufw allow 8080` → `sudo ufw status numbered` (2 reglas) → `sudo ufw delete allow 8080`.
3. Cron cada minuto: `*/10` → `*`, ver el mensaje, restaurar.
4. Contraseña débil: `sudo passwd <usuario>` debe rechazarla (`BAD PASSWORD`).
5. Medir con `time` la copia y el `sha1sum`; validar el pendrive tras `sync` + desmontar/montar (guía rápida, sección 6).
6. `README.md` + `signature.txt` en el repositorio; `git ls-files`; clone limpio.

## 5. Plan de mañana (orden recomendado, con lugares)

1. 🖥️ **CLUSTER** — comprobar que el maestro sigue firmado:
   ```
   SRC=~/sgoinfre/Cursus/2/Born2beRoot/Born2beRoot.vdi
   time sha1sum "$SRC"             # 4bfa67ca67435ad2398d325b4cfe03d78bc7e16c
   ```
2. 🖥️ **CLUSTER** — borra `Ensayo` (🪟 Remove → Delete all files) y crea una copia nueva:
   ```
   mkdir -p ~/sgoinfre/Cursus/2/Ensayo
   time cp ~/sgoinfre/Cursus/2/backups/Born2beRoot-final.vdi ~/sgoinfre/Cursus/2/Ensayo/Ensayo.vdi
   ```
3. 🪟 **VIRTUALBOX** — New (no Add): ISO `<not selected>`, Skip Unattended, 2048 MB, 2 CPU, EFI no, disco existente `Ensayo.vdi`; red NAT con regla TCP `127.0.0.1:4242 → 10.0.2.15:4242`. Si el 4242 del host falla (`kex_exchange_identification`):
   ```
   VBoxManage controlvm Ensayo natpf1 delete <nombre-regla>
   VBoxManage controlvm Ensayo natpf1 "ssh,tcp,127.0.0.1,4243,10.0.2.15,4242"
   ssh emmmilla@localhost -p 4243
   ```
4. Repite la simulación completa: guía rápida, sección 8 (A-I), y la sección 8 de `born2beroot-pasos-y-guia.md` (comandos de defensa en vivo).
5. Haz los ensayos pendientes de la sección 4 de este documento.
6. Cierre: apagar y borrar `Ensayo`; `sha1sum "$SRC"` otra vez; `README.md`, `signature.txt`, `git ls-files`, clone limpio.
7. Estudio: repasa las preguntas de defensa de la guía (secciones 2-9) y explica en voz alta `monitoring.sh` línea a línea.

## 6. Reglas y lecciones (no las olvides)

- **Mira siempre el prompt:** `emmmilla@emmmilla42` = VM; `emmmilla@c2r?s?` = cluster. `sudo` en el cluster no es el de la VM (*Sorry, try again*).
- `VBoxManage` solo existe en el **cluster**, nunca dentro de la VM.
- **No arrancar el `.vdi` maestro** tras firmar: el sha1 cambia. Todo ensayo, en una copia.
- Cambiar settings de una VM no cambia su `.vdi` (la firma depende solo del `.vdi`). Una VM apagada no reserva puertos.
- `su -` con guion (si no, `visudo`/`ufw` no se encuentran).
- `wall` llega a la **consola**, no a las sesiones SSH (trixie).
- `deluser --remove-home` pide perl; usa `userdel -r`.
- Antes de arrancar una copia, quita la ISO del asistente (si no, sale el instalador) y Hard Disk primero en el orden de arranque.
- Un comando por línea al pegar en la terminal (al juntarlos, el segundo se convierte en argumento del primero).
- Si algo de una guía de internet no está en el subject o en la hoja, pregunta si es obligatorio u opcional antes de aplicarlo (p. ej. `ssh_config` no se toca).

## 7. Datos de referencia

- Login `emmmilla`; hostname `emmmilla42`; VG `LVMGroup`; SSH en 4242 sin root; UFW solo 4242.
- Cron de root: `@reboot /usr/local/bin/monitoring.sh` y `*/10 * * * * /usr/local/bin/monitoring.sh`.
- sudoers: `/etc/sudoers.d/sudo_config` (0440) con `passwd_tries=3`, `badpass_message="Wrong password. Try again."`, `logfile`, `log_input, log_output`, `iolog_dir`, `requiretty`, `secure_path`.
- Contraseñas: `PASS_MAX_DAYS 30`, `PASS_MIN_DAYS 2`, `PASS_WARN_AGE 7`; `pam_pwquality`: `retry=3 minlen=10 ucredit=-1 dcredit=-1 lcredit=-1 maxrepeat=3 reject_username difok=7 enforce_for_root`.
