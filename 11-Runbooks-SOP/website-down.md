# SOP: Website down

1. Reproduce from a client: `curl -v https://www.abctech.local`
   - timeout = network/firewall, refused = service down, 5xx = app/config
2. On Server-01: `systemctl status nginx httpd`
3. Config changed recently? `sudo nginx -t` and
   `sudo apachectl configtest` before any reload.
4. Logs: `sudo tail -50 /var/log/nginx/abc-error.log` and
   `sudo tail -50 /var/log/httpd/error_log`
5. Disk full? `df -h` (full disk takes web servers down too)
6. SELinux denials? `sudo ausearch -m avc -ts recent`

Full story: [Ticket 03](../08-Real-Scenarios/03-website-down.md)

**You know it worked when:** `curl -k -s -o /dev/null -w '%{http_code}'
https://www.abctech.local` returns 200 from a client.
