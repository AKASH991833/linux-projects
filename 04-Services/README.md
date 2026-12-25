# 04 - Services: Apache, Nginx, NFS, Samba, SSH

## Goal

Run the company web stack and file shares on Server-01.

## Layout

```
client browser
      |  :443 TLS
      v
  Nginx (reverse proxy, configs/nginx-reverse-proxy.conf)
      |  http://127.0.0.1:8080
      v
  Apache (vhosts, configs/apache-vhosts.conf)
      |-- www.abctech.local     public website   /var/www/abc-website
      '-- portal.abctech.local  internal only    /var/www/abc-portal
```

## Install and start

```bash
sudo dnf install -y httpd nginx nfs-utils samba samba-client
sudo systemctl enable --now httpd sshd
# Apache listens on 8080 (Nginx owns 80/443):
sudo sed -i 's/^Listen 80$/Listen 8080/' /etc/httpd/conf/httpd.conf
sudo systemctl restart httpd
sudo systemctl enable --now nginx
```

## The config files (copy from configs/)

| File | Goes to | What it does |
|---|---|---|
| [apache-vhosts.conf](configs/apache-vhosts.conf) | /etc/httpd/conf.d/abc-sites.conf | 2 sites on one IP; portal limited to the LAN |
| [nginx-reverse-proxy.conf](configs/nginx-reverse-proxy.conf) | /etc/nginx/conf.d/abc-proxy.conf | TLS in front, proxies to Apache, security headers |
| [exports](configs/exports) | /etc/exports | NFS share of /srv/company-data to the LAN only |
| [smb.conf](configs/smb.conf) | /etc/samba/smb.conf | company-data share for the 5 department groups |

## Self-signed TLS for the lab

```bash
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/pki/tls/private/abctech.key \
  -out /etc/pki/tls/certs/abctech.crt \
  -subj "/CN=www.abctech.local"
sudo nginx -t && sudo systemctl reload nginx
```

## Test each service

```bash
curl -k https://www.abctech.local            # through Nginx -> Apache
sudo testparm                                # Samba config valid?
sudo exportfs -v                             # NFS exports live?
sshd -t && systemctl status sshd             # SSH config valid and running
```

SELinux note (Rocky): if Nginx proxying to Apache is denied, that is SELinux
doing its job: `sudo setsebool -P httpd_can_network_connect on`. More in
[05-Security](../05-Security/).

## Samba/NFS from the client (Client-01)

```bash
sudo mount -t nfs server-01.abc.local:/srv/company-data /mnt/company-data
# or from Windows/Linux desktops:
smbclient //server-01.abc.local/company-data -U rsharma
```

## Apache log paths

Apache 2.4.34+ selects /var/log/apache2 when /etc/debian_version exists and /var/log/httpd otherwise. Verify the directory exists. On Ubuntu/Debian install configs/apache-vhosts.conf in /etc/apache2/sites-available/, enable with `sudo a2ensite apache-vhosts.conf` and check `sudo apache2ctl configtest`. On RHEL use /etc/httpd/conf.d/abc-sites.conf and `sudo httpd -t`. Check before reloading.
