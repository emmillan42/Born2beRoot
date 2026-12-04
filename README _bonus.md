*This project has been created as part of the 42 curriculum by emmmilla.*

# Born2beRoot

## Description

Born2beRoot is a system administration project: build a small, hardened Linux server inside a virtual machine, configure it from the command line, and be able to explain every decision.

The result is a headless Debian 13 server (no graphical environment) that provides:

- A disk with encrypted LVM partitions.
- SSH access on a non-standard port, with root login disabled.
- A firewall that only allows the ports in use (SSH, plus HTTP for the bonus).
- A strict `sudo` configuration with logging.
- A strong password policy.
- A `monitoring.sh` script that broadcasts system information to all terminals at boot and every 10 minutes.
- Bonus: a WordPress website (lighttpd, MariaDB, PHP) and an extra security service (fail2ban).

### Operating system choice: Debian vs Rocky Linux

I chose **Debian 13 "trixie"** (netinst, installed without a desktop).

| | Debian | Rocky Linux |
|---|---|---|
| Origin | Independent community distribution | Community rebuild of Red Hat Enterprise Linux |
| Package system | `dpkg` / `apt` (`.deb`) | `rpm` / `dnf` (`.rpm`) |
| Mandatory access control | AppArmor (enabled by default) | SELinux (enabled by default) |
| Default firewall tooling | UFW is easy to install | firewalld |
| Release model | Stable releases, very large package archive | Long-term, enterprise-oriented support |

*Advantages of Debian:* very stable, large community and documentation, a huge package archive, lightweight minimal installs, and an easier learning curve for a first server. *Disadvantages:* older package versions in stable, no commercial support by default, and fewer enterprise-oriented tools than the RHEL family.
*Advantages of Rocky:* binary compatible with RHEL, long support cycles, and SELinux and firewalld integrated by default. *Disadvantages:* more complex to configure at the start (SELinux policies), a smaller package selection without extra repositories, and a steeper learning curve.

### Main design choices

**Partitioning (BIOS/MBR, LUKS + LVM).** `/boot` (500 MB, ext4) sits outside the encryption, because GRUB must read it before the disk can be unlocked. The rest of the disk is one encrypted physical volume (`sda5_crypt`) that holds the volume group `LVMGroup`, with these logical volumes:

| Logical volume | Size | Mount point |
|---|---|---|
| root | 10 GB | `/` |
| swap | 2.3 GB | swap |
| home | 5 GB | `/home` |
| var | 3 GB | `/var` |
| srv | 3 GB | `/srv` |
| tmp | 3 GB | `/tmp` |
| var-log | 4 GB | `/var/log` |

Separate partitions keep a full `/tmp` or `/var/log` from stopping the whole system, and they allow different mount options per area.

**Security policies.**
- *SSH:* `sshd` listens on port **4242** and `PermitRootLogin no`. Users log in as themselves and escalate with `sudo`.
- *Firewall:* UFW is enabled and only allows port **4242** (SSH) and port **80** (HTTP, for the WordPress bonus).
- *sudo* (`/etc/sudoers.d/sudo_config`): 3 password attempts, a custom wrong-password message, a TTY is required, a restricted `secure_path`, and every command is logged (input and output) to `/var/log/sudo/`.
- *Passwords:* they expire after 30 days, can be changed after at least 2 days, and users get a warning 7 days before expiry (`/etc/login.defs`, applied to existing users with `chage`). Quality rules are enforced with `pam_pwquality`: minimum 10 characters, at least one uppercase letter, one lowercase letter and one digit, no more than 3 identical consecutive characters, no username inside the password, at least 7 characters different from the previous one, and the rules also apply to root.
- *AppArmor* is loaded at boot.

**User management.** The user `emmmilla` belongs to the `sudo` and `user42` groups. The hostname is `emmmilla42`.

**Services installed.** What the subject requires: `ssh`, `ufw` and `cron`, plus `sudo` and `libpam-pwquality`. For the bonus: `lighttpd`, `php-cgi`, `php-mysql`, `php-xml`, `mariadb-server` and `fail2ban`. There is no graphical environment, and no NGINX or Apache.

**monitoring.sh.** It lives in `/usr/local/bin/monitoring.sh` (owner root, mode 755) and is run by root's crontab with `@reboot` and `*/10 * * * *`. It collects the architecture, physical and virtual CPUs, memory and disk usage, CPU load, last boot, LVM status, TCP connections, logged-in users, IP and MAC address, and the number of `sudo` commands. It broadcasts the result with `wall`. On Debian 13, `wall` does not reach SSH sessions: `systemd-logind` registers them without a TTY, and `wall` only writes to sessions with one. So the script also writes the same message to the `/dev/pts/*` terminals that `wall` did not cover, to reach every terminal as the subject asks.

### Comparisons

**Debian vs Rocky Linux:** see the table above.

**AppArmor vs SELinux.** Both are Linux Security Modules that implement mandatory access control, confining programs beyond normal file permissions. AppArmor is *path-based*: profiles are written per program and refer to file paths, so it is simpler to read and write. SELinux is *label-based*: every file, process and port has a security context, and policy rules say which contexts can interact. It is more fine-grained and powerful, but harder to configure and debug. Debian uses AppArmor by default and the RHEL family uses SELinux.

**UFW vs firewalld.** Both are front-ends to the kernel firewall (netfilter). UFW ("Uncomplicated Firewall") has a simple command syntax (`ufw allow 4242`) and a basic model of a default policy plus rules, so it suits single servers. firewalld uses *zones* and *services*, can change rules at runtime without dropping connections, and is the default on Rocky/RHEL. It is more flexible for complex networks, but heavier to learn.

**VirtualBox vs UTM.** VirtualBox is a free hypervisor for x86 hosts (Linux, Windows, Intel macOS) that runs on top of the host OS (a type 2 hypervisor). It is what I used. UTM is built on QEMU and Apple's virtualization framework and targets macOS, especially Apple Silicon (ARM), where VirtualBox does not run x86 guests. VirtualBox is simpler on x86 PCs, while UTM is the practical choice on a Mac M1 or later.

## Bonus

- **Partitions:** the encrypted LVM layout described above is the bonus partition structure.
- **WordPress** (lighttpd + MariaDB + PHP):
  - `lighttpd` serves `/var/www/html` on port 80. PHP is run through FastCGI: the `php-cgi` interpreter is connected to `lighttpd` with the `fastcgi` and `fastcgi-php` modules (`lighty-enable-mod`). `php-mysql` lets PHP talk to MariaDB, and `php-xml` provides the XML extensions WordPress uses.
  - `MariaDB` listens only on `127.0.0.1:3306`, so no firewall port is needed for it. It has one database for WordPress and one dedicated database user that only has privileges on that database (least privilege).
  - The WordPress files are owned by `www-data` (the user `lighttpd` runs as), and `wp-config.php`, which holds the database password, is readable only by its owner and group (mode 640).
  - UFW allows port 80, and VirtualBox forwards host port 8080 to guest port 80.
- **Extra service: fail2ban.** It reads the SSH log (systemd journal) and bans, for a short time, any IP that fails to log in 3 times within 10 minutes. I chose it because it protects the SSH service (port 4242) against brute-force attempts, which fits the security goal of the project. It is configured in `/etc/fail2ban/jail.local` (`jail.conf` is overwritten on package updates) with the `sshd` jail on port 4242. The VirtualBox host (`10.0.2.2`, how NAT shows the host to the VM) is in `ignoreip`, so repeated failed logins from the host or an evaluator do not lock out SSH.

## Instructions

The repository contains only this `README.md` and `signature.txt`. The virtual machine itself is not in the repository: it is evaluated from its `.vdi` disk image.

1. **Check the signature.** `signature.txt` holds the SHA-1 of the `.vdi` file. Compare it with the disk image to be evaluated:
   ```
   sha1sum Born2beRoot.vdi
   cat signature.txt
   ```
   The two values must be identical. Starting the VM changes the `.vdi` and therefore its signature, so evaluate a **copy** of the disk and never boot the original.
2. **Create the VM from the copy** in VirtualBox with **New** (not *Add*): Linux / Debian 64-bit, 2 GB RAM, 2 CPUs, EFI disabled, **no ISO** (leave `<not selected>`; the wizard may auto-fill the Debian ISO and the installer would start), and the copied `.vdi` as an existing hard disk. In NAT → Port Forwarding, add TCP `127.0.0.1:4242 → 10.0.2.15:4242` (use another host port if 4242 is busy, e.g. `4243 → 4242`, and connect with `-p 4243`). For the WordPress bonus, also add TCP `127.0.0.1:8080 → 10.0.2.15:80`.
   - **If VirtualBox reports that a hard disk with the same UUID already exists** (the original VM is registered on the same machine), assign a new UUID **to the copy only**, then add it again:
     ```
     VBoxManage internalcommands sethduuid /path/to/copy.vdi
     ```
     This modifies the copy, so its signature changes. That is why the signature must be checked **before** duplicating the disk (step 1), and the original `.vdi` must never be modified.
3. **Boot the VM** and enter the disk encryption passphrase on the console.
4. **Log in** on the console as `emmmilla`. To see the WordPress site, open `http://localhost:8080` in the host's browser (admin panel at `/wp-admin`). To use SSH from the host:
   ```
   ssh emmmilla@localhost -p 4242
   ```
   Root cannot log in over SSH.

## Resources

- Debian documentation: https://www.debian.org/doc/
- The Debian Administrator's Handbook: https://debian-handbook.info/
- Debian Wiki, AppArmor: https://wiki.debian.org/AppArmor
- Debian Wiki, UFW: https://wiki.debian.org/Uncomplicated%20Firewall%20%28ufw%29
- Rocky Linux documentation: https://docs.rockylinux.org/
- firewalld documentation: https://firewalld.org/documentation/
- VirtualBox manual: https://www.virtualbox.org/manual/
- UTM documentation: https://docs.getutm.app/
- Manual pages: `sudoers(5)`, `sshd_config(5)`, `ufw(8)`, `crontab(5)`, `pam_pwquality(8)`, `login.defs(5)`, `chage(1)`, `wall(1)`, `loginctl(1)`, `lvm(8)`, `cryptsetup(8)`

### Use of AI

AI (Claude) was used as a study and review aid, not as a source of unexplained code:

- To explain concepts (LVM and LUKS, `sudoers`, PAM password quality, UFW, cron, AppArmor vs SELinux).
- To review my configuration against the subject and the evaluation sheet.
- To help write and debug the `monitoring.sh` script and an installation helper script, including finding that `wall` does not reach SSH sessions on Debian 13.
- To guide the bonus setup (WordPress stack and fail2ban), including diagnosing why fail2ban did not count failed logins from the VM's own IP.
- To help prepare defense questions and to draft this README.

I configured the virtual machine myself and I have reviewed, tested and can explain every line of the files I present.
