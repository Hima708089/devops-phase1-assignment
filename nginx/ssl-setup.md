# HTTPS and Security

## Self-signed certificate
```bash
sudo mkdir -p /etc/ssl/company-app
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/company-app/private.key \
  -out /etc/ssl/company-app/fullchain.crt -subj "/CN=app.company.local"
sudo chmod 600 /etc/ssl/company-app/private.key
```
The private key is not stored in this repository.

## Settings in configurations/company-app.conf
- HTTP redirects to HTTPS (301)
- server_tokens off hides the version
- Body size 10m, with client and proxy timeouts
- /admin/metrics allows only listed IP addresses
- Security headers: nosniff, X-Frame-Options, Referrer-Policy, Permissions-Policy, HSTS
- Backends listen only on 127.0.0.1
- NGINX is enabled to start after reboot

## Validate and roll back
```bash
sudo cp /etc/nginx/sites-available/company-app ~/company-app.good   # backup
sudo nginx -t && sudo systemctl reload nginx                        # validate, then apply
sudo cp ~/company-app.good /etc/nginx/sites-available/company-app   # roll back
sudo nginx -t && sudo systemctl reload nginx
```
