# NGINX Troubleshooting

| Problem | How I checked | Root cause | Fix |
| --- | --- | --- | --- |
| API returns 502, frontend works | curl gave 502; error log showed connect() failed (111) to port 5000 | Backend was stopped | Started the backend |
| 403 for a file that exists | namei -l showed -rw------- root | NGINX user could not read the file | chmod 644 |
| localhost works, domain does not | Domain timed out; getent showed 192.0.2.1 | Wrong entry in /etc/hosts | Restored the correct entry |
| NGINX fails to restart | nginx -t reported unknown directive in conf.d/broken.conf | Invalid configuration | Removed the file, tested, restarted |
| One backend down, other healthy | API gave 502 while / gave 200 | Only the port 5000 service was down | Started that service |

Each fault was created on purpose for practice.
