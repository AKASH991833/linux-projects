# Ticket 03: "The website is down"

**Symptom:** employees report www.abctech.local does not load.

**Diagnosis (outside in):**

```bash
# from a client:
curl -v https://www.abctech.local          # timeout? refused? 5xx?
dig www.abctech.local                      # DNS still answers?

# on Server-01:
systemctl status nginx httpd               # is each service up?
ss -tuln | grep -E ':80|:443|:8080'        # is anything listening?
sudo tail -50 /var/log/nginx/abc-error.log # what broke?
sudo nginx -t                              # config error after a change?
df -h /                                    # full disk kills web servers too
```

**Root cause found:** someone edited abc-proxy.conf and Nginx failed to
reload; `nginx -t` pointed at the exact bad line (missing semicolon).

**Fix:** correct the line, `sudo nginx -t`, then `sudo systemctl reload nginx`.

**Prevention:** every config change goes through `nginx -t` /
`apachectl configtest` before reload; last-known-good configs are in git
(this repo under [../04-Services/configs/](../04-Services/configs/));
Grafana alert on HTTP 5xx rate.
