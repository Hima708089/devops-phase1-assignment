# Directory Structure and Permissions

## Create the directories
```bash
sudo mkdir -p /opt/company-app/{app,logs,backups,config}
cd /opt/company-app
```

## Set owner and permissions
```bash
sudo chown root:developers app
sudo chown root:devops config logs backups
sudo chmod 2770 app config logs
sudo chmod 2750 backups
```
- 7 = read, write, enter. 5 = read, enter. 0 = no access
- The leading 2 (setgid) makes new files take the folder's group

## Give extra access with ACLs
```bash
sudo setfacl -m g:devops:rwx,u:appsvc:rx app
sudo setfacl -m u:appsvc:rx config
sudo setfacl -m g:monitoring:rx,u:appsvc:rwx logs
sudo setfacl -d -m g:developers:rwx,g:devops:rwx,u:appsvc:rx,o::--- app
sudo setfacl -d -m g:devops:rwx,u:appsvc:rx,o::--- config
sudo setfacl -d -m g:devops:rwx,g:monitoring:rx,u:appsvc:rwx,o::--- logs
```
`appsvc` is the account that runs the application. `-d` applies the rule to new files.

## Test results
| Test | Result |
| --- | --- |
| sonali creates a file in app | Allowed |
| sonali lists config | Permission denied |
| rohit creates a file in config | Allowed |
| ankit reads logs/app.log | Allowed |
| ankit writes logs/app.log | Permission denied |

## Problem: developer cannot modify a file
Reproduce:
```bash
sudo install -o root -g root -m 644 /dev/null app/settings.py
```
Check:
```bash
id sonali
sudo ls -l app/settings.py
sudo getfacl app/settings.py
```
Cause: the file was `-rw-r--r-- root root`, so developers could only read it.

Fix, without chmod 777:
```bash
sudo chgrp developers app/settings.py
sudo chmod 664 app/settings.py
sudo setfacl -m g:devops:rw app/settings.py
```
Result: `-rw-rw-r--+ root developers`, and sonali could write to it.

## Disk space
```bash
df -h /
sudo du -xh --max-depth=1 / 2>/dev/null | sort -rh | sed -n '2,6p'
```
The disk was 12% used (394G free).

| Directory | Size | Action |
| --- | --- | --- |
| /var | 22G | Clean only old logs and cache |
| /home | 17G | Keep, user files |
| /usr | 9.0G | Keep, installed software |
| /opt | 826M | Keep, applications |
| /boot | 310M | Keep, needed to boot |

Cleanup:
```bash
sudo journalctl --vacuum-time=30d
sudo apt clean
```
The journal went from 1.2G to 312M. Container data in /var/lib/containerd (14G) was not touched.

## High CPU and memory processes
```bash
ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu | head -6
ps -eo pid,user,%cpu,%mem,comm --sort=-%mem | head -6
```
Highest CPU was Chrome (13.2%). Highest memory was Teams (8.3%).

Investigation of Teams:
```bash
ps -fp PID
sudo ls -l /proc/PID/exe
pstree -sp PID
sudo ss -tunp | grep "pid=PID,"
```
The owner, path (/opt/teams-for-linux) and parent process were expected, and it had no network connections at that time. It was treated as legitimate and not stopped.

A process would be suspicious if it ran from /tmp, had a random name or made unknown connections.

## Scheduled backup
Script: `backup-script.sh`, installed as `/usr/local/sbin/company-app-backup.sh`.

Cron entry in `/etc/cron.d/company-app-backup` (daily at 2 a.m.):
```
0 2 * * * root /usr/local/sbin/company-app-backup.sh daily >> /var/log/company-app-backup.log 2>&1
```
File names include date and time, so old backups are not overwritten. Only the newest 7 daily backups are kept.

## Recovery
1. Extract to a temporary folder (tested, all files were present):
```bash
sudo mkdir /tmp/restore
sudo tar --acls -xzf /opt/company-app/backups/BACKUP-FILE.tar.gz -C /tmp/restore
```
2. Check the files, then copy back what is needed:
```bash
sudo cp -a /tmp/restore/company-app/app/. /opt/company-app/app/
sudo cp -a /tmp/restore/company-app/config/. /opt/company-app/config/
```
3. Verify permissions with `getfacl`, then remove `/tmp/restore`.

Retention test: added 8 old dummy files and ran a daily backup; only 7 daily files remained.
