#!/usr/bin/env python3
"""Receives Alertmanager webhooks, appends one line per alert to /var/log/alerts/alerts.log"""
import json, time
from http.server import BaseHTTPRequestHandler, HTTPServer
class H(BaseHTTPRequestHandler):
    def do_POST(self):
        n = int(self.headers.get("Content-Length", 0))
        data = json.loads(self.rfile.read(n) or b"{}")
        with open("/var/log/alerts/alerts.log", "a") as f:
            for a in data.get("alerts", []):
                f.write("%s %s %s %s instance=%s job=%s msg=%s\n" % (
                    time.strftime("%Y-%m-%dT%H:%M:%S%z"),
                    a.get("status"), a.get("labels", {}).get("severity"),
                    a.get("labels", {}).get("alertname"),
                    a.get("labels", {}).get("instance"),
                    a.get("labels", {}).get("job"),
                    a.get("annotations", {}).get("summary")))
        self.send_response(200); self.end_headers(); self.wfile.write(b"ok")
    def log_message(self, *a): pass
HTTPServer(("127.0.0.1", 9101), H).serve_forever()
