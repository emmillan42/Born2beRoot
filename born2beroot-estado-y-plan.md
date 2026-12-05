# Born2beRoot — ESTADO Y PLAN (empieza por aquí)

Última actualización: 5-dic-2026. Documento corto para retomar la sesión sin releer el historial.

## 0. Estado: PROYECTO ENTREGADO Y EVALUADO

- **Entrega final = versión con bonus** (`Born2beBonus`): obligatorio + WordPress (lighttpd + MariaDB + PHP) + fail2ban como servicio libre. Monitoring en la opción B (consola + SSH).
- Firma entregada (`signature.txt`): `9da5c4669513d921aea8cc78d9a65a53351be5f1`. Repositorio verificado con clone limpio: solo `README.md` y `signature.txt`.
- **Primera evaluación (5-dic): excelente.**
- Simulacro previo (4-dic) sobre una copia: revisión general, SSH, sudo, usuario y grupo `evaluating`, UFW, monitoring por cron, WordPress y fail2ban en vivo. Todo correcto.
- Lo único que queda abierto es opcional: ver sección 4.

## 1. Qué documento usar para qué

| Documento (en el Project) | Para qué |
|---|---|
| `claude/born2beroot-estado-y-plan.md` | Este: estado actual y datos clave |
| `claude/born2beroot-pasos-y-guia.md` | Guía de estudio y defensa: qué hace cada comando, `monitoring.sh` explicado, comandos de defensa en vivo, preguntas y respuestas, y la sección 12 del bonus |
| `claude/born2beroot-reinstalacion-rapida.md` | Rehacer la VM desde cero en ~1 h; sección 8 = simulación de la evaluación; sección 9 = ensayo rápido y bonus |
| `claude/setup_b2br.sh` / `setup_b2br_noinstall.sh` | Scripts de configuración (con y sin instalación de paquetes) |
| `claude/monitoring_B_all_terminals.sh` | Monitoring opción B (`wall` + SSH); la entregada |
| `claude/monitoring_A_wall.sh` | Monitoring opción A (solo `wall`); alternativa |
| `claude/check_monitoring.sh` | Comprobador de ensayo (no va al repositorio) |

Leyenda de lugares: 🖥️ CLUSTER · 🟦 SSH · ⬛ CONSOLA · 🔴 ROOT · 🪟 VIRTUALBOX. Los docs `modulo04-*` son de otro proyecto.

## 2. Versiones, firmas y copias

| Versión | sha1 (firma) | Dónde está |
|---|---|---|
| **Bonus (entregada)** | `9da5c4669513d921aea8cc78d9a65a53351be5f1` | `~/sgoinfre/Cursus/2/Born2beBonus/Born2beBonus.vdi`, `backups/Born2beRoot-Bonus.vdi`, pendrive `Born2beRoot-Bonus.vdi`. Hash en `~/sgoinfre/Cursus/2/signature_bonus.txt` |
| RC B (sin bonus, opción B) | `b1c864222ef9ed2c7e82d94c37ebe81694bf24da` | `~/sgoinfre/Cursus/2/RC_B/RC_B.vdi`, `backups/Born2beRoot-RCB.vdi`, pendrive `Born2beRoot-RCB.vdi` |
| RC A (sin bonus, opción A) | `4bfa67ca67435ad2398d325b4cfe03d78bc7e16c` | `backups/Born2beRoot-final.vdi`, pendrive `Born2beRoot-final.vdi` |

- Los `.vdi` firmados **no se arrancan nunca**: el sha1 cambia al arrancar. Todo ensayo, en una copia.
- El `.vdi` antiguo de `~/sgoinfre/Cursus/2/Born2beRoot/` fue modificado/borrado: no vale como firmado.
- En 🪟 VirtualBox, `Born2beBonus` se quita de la lista con **Remove Only** (sin *Delete all files*).
- Repositorio: `README.md` (inglés, con sección Bonus) y `signature.txt` con la firma del bonus.

## 3. Lecciones de esta fase (no las olvides)

- **`~/sgoinfre` es NFS** (red compartida): copiar o calcular `sha1sum` de un `.vdi` de ~3,8 GB tardó ~10 min cada vez, y `/proc/pressure/io` marcaba ~60 % de espera. Para ensayar: leer del **pendrive** (≈460 MB/s) y copiar a `/tmp/ensayo/` (disco local): copia y sha1 en ~28 s cada uno. `/tmp` es local a esa máquina del cluster; al terminar, Remove Only en VirtualBox y `rm -rf /tmp/ensayo`. Tu `/home` del cluster tiene solo ~4,7 GB: no copies `.vdi` ahí.
- **Nunca registres ni arranques el `.vdi` del pendrive ni el de `sgoinfre`**: solo la copia de ensayo.
- La VM de ensayo se creó con 1 CPU por defecto; el monitoring mostró `#vCPU: 1`. Es correcto: cuenta lo que ve.
- **UFW con el puerto 80 abierto** (bonus): el subject pide solo 4242 en la parte obligatoria. Díselo al evaluador antes de que lo vea: es la entrega con bonus, el 80 es de WordPress y está documentado en el README.
- fail2ban: ver sección 12 de la guía. En el ensayo, tras 3 fallos el `ssh` se queda colgado: es el baneo funcionando (Ctrl+C, `fail2ban-client status sshd` y `unbanip`).
- **Mira siempre el prompt:** `emmmilla@emmmilla42` = VM; `emmmilla@c2r?s?` = cluster. `VBoxManage` solo existe en el cluster.
- `su -` con guion; un comando por línea al pegar; `userdel -r` en lugar de `deluser --remove-home`.
- `wall` llega a la consola, no a SSH en Debian 13; la opción B cubre SSH.

## 4. Pendiente (todo opcional)

1. Cambiar la contraseña de la base de datos de WordPress (quedó expuesta en el chat) si la VM se vuelve a usar; no afecta a lo entregado.
2. Error de RSS en el panel de WordPress: caché/no requerido. No es parte del subject.
3. Si vuelve a haber otra evaluación: repasar sección 12 de la guía (bonus) y las preguntas de defensa de `monitoring.sh`.

## 5. Datos de referencia

- Login `emmmilla`; hostname `emmmilla42`; VG `LVMGroup`; SSH en 4242 sin root; UFW: 4242 y 80 (bonus).
- Cron de root: `@reboot /usr/local/bin/monitoring.sh` y `*/10 * * * * /usr/local/bin/monitoring.sh`.
- sudoers: `/etc/sudoers.d/sudo_config` (0440) con `passwd_tries=3`, `badpass_message="Wrong password. Try again."`, `logfile`, `log_input, log_output`, `iolog_dir`, `requiretty`, `secure_path`.
- Contraseñas: `PASS_MAX_DAYS 30`, `PASS_MIN_DAYS 2`, `PASS_WARN_AGE 7`; `pam_pwquality`: `retry=3 minlen=10 ucredit=-1 dcredit=-1 lcredit=-1 maxrepeat=3 reject_username difok=7 enforce_for_root`.
- Red VirtualBox (NAT): 4242→4242 (SSH) y 8080→80 (WordPress, `http://localhost:8080`).
