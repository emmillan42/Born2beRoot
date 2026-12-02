#!/bin/bash
# check_monitoring.sh - comprobaciones rápidas del monitoring.sh instalado.
# Uso (en la VM, como root):  bash check_monitoring.sh
# No modifica nada. Ejecuta monitoring.sh UNA vez (el mensaje saldrá en las terminales).
# Es solo una ayuda para ensayar; no va al repositorio de entrega.

F=/usr/local/bin/monitoring.sh

if [ "$(id -u)" -ne 0 ]; then
	echo "Ejecuta como root (su -)" >&2
	exit 1
fi

echo "== 1. Fichero (debe ser 755 root:root) =="
ls -l "$F"
stat -c '%a %U:%G' "$F"

echo "== 2. Shebang y sintaxis =="
head -n 1 "$F"
bash -n "$F" && echo "sintaxis OK"

echo "== 3. Usa wall (el subject lo pide) =="
grep -n 'wall' "$F"

echo "== 4. Errores al ejecutar (stderr debe quedar vacío) =="
err=$("$F" 2>&1 >/dev/null)
if [ -z "$err" ]; then
	echo "SIN ERRORES"
else
	echo "ERRORES:"
	echo "$err"
fi

echo "== 5. Terminales abiertas =="
echo "-- sesiones de logind (TTY vacío = sesión SSH que wall no ve) --"
loginctl list-sessions
echo "-- pts abiertas --"
ls /dev/pts | grep -E '^[0-9]+$'

echo "== 6. Cron =="
crontab -l | grep monitoring

echo
echo "AHORA MIRA cada terminal (consola y sesiones SSH):"
echo "  - debe aparecer UNA sola vez el mensaje de 12 líneas con '#'"
echo "  - sin líneas de error"
