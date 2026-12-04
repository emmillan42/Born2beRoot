#!/bin/bash
# Born2beRoot - configuración post-instalación (Debian 13) - VERSIÓN SIN INSTALACIÓN
# Requiere instalados a mano: sudo openssh-server ufw libpam-pwquality cron
# Uso: como root (su -)  ->  bash setup_b2br_noinstall.sh
# Reproduce los pasos hechos a mano (salvo instalar paquetes): grupos, SSH, UFW, sudo,
# política de contraseñas, monitoring.sh y cron.
# NO cambia contraseñas: eso se hace a mano al final (passwd).

set -e

LOGIN="emmmilla"

if [ "$(id -u)" -ne 0 ]; then
	echo "Ejecuta como root (su -)" >&2
	exit 1
fi

echo "== 1. Comprobación de paquetes (este script NO instala nada) =="
missing=""
for pkg in sudo openssh-server ufw libpam-pwquality cron; do
	dpkg -s "$pkg" >/dev/null 2>&1 || missing="$missing $pkg"
done
if [ -n "$missing" ]; then
	echo "Faltan paquetes:$missing" >&2
	echo "Instálalos a mano:  apt install$missing" >&2
	exit 1
fi

echo "== 2. Grupos =="
getent group user42 >/dev/null || addgroup user42
usermod -aG sudo,user42 "$LOGIN"     # equivale a: adduser emmmilla sudo / user42

echo "== 3. SSH: puerto 4242, sin root =="
sed -i -E 's/^#?Port .*/Port 4242/' /etc/ssh/sshd_config
sed -i -E 's/^#?PermitRootLogin .*/PermitRootLogin no/' /etc/ssh/sshd_config
sshd -t
systemctl restart ssh

echo "== 4. UFW: solo 4242 =="
ufw allow 4242
ufw --force enable

echo "== 5. sudo =="
mkdir -p /var/log/sudo
chmod 700 /var/log/sudo
cat > /tmp/sudo_config <<'SUDO'
Defaults  passwd_tries=3
Defaults  badpass_message="Wrong password. Try again."
Defaults  logfile="/var/log/sudo/sudo.log"
Defaults  log_input, log_output
Defaults  iolog_dir="/var/log/sudo"
Defaults  requiretty
Defaults  secure_path="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/snap/bin"
SUDO
visudo -cf /tmp/sudo_config
install -o root -g root -m 440 /tmp/sudo_config /etc/sudoers.d/sudo_config
rm -f /tmp/sudo_config

echo "== 6. Política de contraseñas =="
sed -i -E 's/^PASS_MAX_DAYS.*/PASS_MAX_DAYS\t30/' /etc/login.defs
sed -i -E 's/^PASS_MIN_DAYS.*/PASS_MIN_DAYS\t2/'  /etc/login.defs
sed -i -E 's/^PASS_WARN_AGE.*/PASS_WARN_AGE\t7/'  /etc/login.defs
chage -M 30 -m 2 -W 7 root
chage -M 30 -m 2 -W 7 "$LOGIN"
sed -i -E 's/^password\s+requisite\s+pam_pwquality\.so.*/password\trequisite\t\t\tpam_pwquality.so retry=3 minlen=10 ucredit=-1 dcredit=-1 lcredit=-1 maxrepeat=3 reject_username difok=7 enforce_for_root/' /etc/pam.d/common-password
grep -q "pam_pwquality.so retry=3 minlen=10" /etc/pam.d/common-password || {
	echo "ERROR: no se encontró la línea de pam_pwquality en common-password" >&2
	exit 1
}

echo "== 7. monitoring.sh =="
cat > /usr/local/bin/monitoring.sh <<'MON'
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
MON
chmod 755 /usr/local/bin/monitoring.sh

echo "== 8. cron (crontab de root) =="
printf '@reboot /usr/local/bin/monitoring.sh\n*/10 * * * * /usr/local/bin/monitoring.sh\n' | crontab -

echo
echo "================ VERIFICACIÓN ================"
getent group sudo user42
sshd -T | grep -Ei '^(port|permitrootlogin)'
ufw status
ls -l /etc/sudoers.d/sudo_config
visudo -cf /etc/sudoers.d/sudo_config
grep -E '^PASS_' /etc/login.defs
grep -n 'pwquality' /etc/pam.d/common-password
chage -l "$LOGIN" | grep -E 'Minimum|Maximum|warning'
ls -l /usr/local/bin/monitoring.sh
crontab -l | grep monitoring
echo "=============================================="
echo "FALTA A MANO: passwd root  y  passwd $LOGIN  (cumpliendo la política)"
