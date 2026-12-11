# DevOps Phase 1 Assignment

## Environment
Ubuntu laptop (ThinkPad L14), NGINX, Python test backends on ports 3000 and 5000.

## Assignment 1: Linux
See [user-management.md](linux/user-management.md), [permissions.md](linux/permissions.md) and [backup-script.sh](linux/backup-script.sh).

## Assignment 2: Bash monitoring
Script: [server-health.sh](bash/server-health.sh). It checks CPU, memory, disk, NGINX, ports 80 and 443, and both backends.

Run:
```bash
./bash/server-health.sh /tmp/health.log
```
Exit codes: 0 = no critical failure, 2 = critical failure, 64 = wrong input.

Cron (every 5 minutes):
```
*/5 * * * * root /usr/local/bin/server-health.sh /var/log/server-health.log >/dev/null 2>&1
```

Failure test: NGINX was stopped. The script reported NGINX and ports 80 and 443 as CRITICAL and exited with 2. After a restart it exited with 0.

### Issue encountered
- Symptom: port 5000 returned 404.
- Cause: the script checked `/api/health`, but the backend uses `/health`.
- Fix: corrected the URL.

## Assignment 3: Networking
[troubleshooting-report.md](networking/troubleshooting-report.md): a firewall rule dropped port 443. Found with curl, tcpdump and iptables.

## Assignment 4: NGINX reverse proxy
NGINX serves app.company.local. `/` goes to port 3000 and `/api/` to port 5000. Backends listen only on 127.0.0.1.
- [Configuration](nginx/configurations/company-app.conf)
- [Troubleshooting](nginx/troubleshooting.md)

## Assignment 5: Security
[ssl-setup.md](nginx/ssl-setup.md): HTTPS, redirect, headers, limits, IP allowlist and rollback.
The allowlisted endpoint returned 403 from the laptop's network IP.

## Reproduce and test
1. Follow the commands in linux/.
2. Install nginx, create the certificate (nginx/ssl-setup.md).
3. Copy company-app.conf to /etc/nginx/sites-available/company-app and link it in sites-enabled.
4. Copy custom-50x.html to /usr/share/nginx/html/ and add `127.0.0.1 app.company.local` to /etc/hosts.
5. In nginx/configurations, run `python3 backend.py`. In another terminal run `python3 -m http.server 3000 --bind 127.0.0.1`.
6. Test:
```bash
curl -I http://app.company.local/            # 301
curl -kI https://app.company.local/          # 200
curl -k https://app.company.local/api/hello  # API reply
```

## Limitations
- The test backends are started manually and do not restart after reboot (NGINX does).
- UFW was left inactive on this shared development laptop; backends are protected by binding to 127.0.0.1.

## Evidence
See the [screenshots](screenshots/) folder.

## Approach (Assignment 1)
Team groups, setgid folders with ACLs, and a tar backup run by cron.

## Other issues I faced
- A developer could not edit a file owned by root:root. Fixed the group and permissions.
- The HTTP redirect showed the NGINX version. Added `server_tokens off` to the port 80 block.
