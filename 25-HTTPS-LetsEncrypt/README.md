# HTTPS with Let's Encrypt: a real, browser-trusted cert on the lab terminal

The practice web terminal (`https://<vm-ip>.nip.io`) is protected by a REAL
Let's Encrypt certificate - not self-signed, not staged. This section
documents and verifies that live deployment instead of issuing a duplicate
(re-issuing what already works would just burn LE rate limits).

Proof capture: [../RHEL-Test/raw/53-https-letsencrypt.txt](../RHEL-Test/raw/53-https-letsencrypt.txt).

## How it works

```
Browser -> https://13-200-47-239.nip.io (nip.io maps the name to the VM's IP)
        -> nginx 443 on the Ubuntu VM (ECDSA cert from Let's Encrypt, YE1)
        -> basic auth gate -> ttyd web terminal on 127.0.0.1:7681

Issuance + renewal (certbot):
  http-01 challenge via the webroot authenticator (LE fetches a token file
  over port 80; no DNS API needed) -> cert lands in /etc/letsencrypt/live/
  -> certbot.timer runs twice daily and renews when <30 days remain
```

## What the proof shows (capture 53)

1. `certbot certificates`: ECDSA cert for `13-200-47-239.nip.io`, valid
   90 days (Oct 17 -> Jan 15).
2. The nginx site: `listen 443 ssl`, the LE fullchain/key, basic-auth gate,
   proxy to the terminal. Port 80 only redirects.
3. Renewal: `authenticator = webroot` in the renewal conf, `certbot.timer`
   active (it ran the same morning).
4. Local handshake: `Verification: OK`.
5. External check from an outside network with NO `-k`: chain verifies
   (`Verify return code: 0 (ok)`); the 401 after TLS is the terminal's
   basic-auth gate working as designed.

## Reproduce this setup

```bash
sudo apt install certbot nginx
sudo certbot certonly --webroot -w /var/www/html -d 13-200-47-239.nip.io
# nginx: listen 443 ssl + ssl_certificate /etc/letsencrypt/live/<name>/fullchain.pem
systemctl list-timers | grep certbot   # renewal is already automatic
```

Notes: nip.io turns any IP into a DNS name for free (no domain purchase);
Let's Encrypt is free (no card); the http-01 challenge needs inbound port 80
open while issuing/renewing. A staging dry run (`--staging --dry-run`) is the
safe way to rehearse against a real flow without touching production rate
limits.
