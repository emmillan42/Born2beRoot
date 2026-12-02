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

msg="#Architecture: $arch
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

# SEND TO ALL TERMINALS
# 1) wall: console(s) and every session that logind reports with a TTY
wall "$msg"

# 2) SSH sessions (/dev/pts/N): in Debian 13 logind registers them without TTY,
#    so wall skips them. Write to those pts that wall did not already cover.
banner="Broadcast message from root@$(hostname) ($(date '+%a %b %e %H:%M:%S %Y')):"
for t in /dev/pts/[0-9]*; do
	[ -c "$t" ] || continue
	loginctl list-sessions --no-legend 2>/dev/null | grep -qw "${t#/dev/}" && continue
	{ printf '\n%s\n\n%s\n\n' "$banner" "$msg"; } 2>/dev/null > "$t"
done
