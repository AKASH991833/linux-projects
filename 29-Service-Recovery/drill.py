#!/usr/bin/env python3
"""End-to-end failover and failback for two disposable lab nodes."""

import argparse
from datetime import datetime, timezone
from html import escape
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import shlex
import socket
import subprocess as sp
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.request

HERE = Path(__file__).resolve().parent
VM_APP = "/opt/abc-recovery/service.py"
VM_DB = "/var/lib/abc-recovery/app.db"
VM_STAGE = "/var/lib/abc-recovery"
# Runbooks and machine evidence use this shared unit name.
UNIT = "abc-recovery.service"


def require(test, message):
    if not test:
        raise RuntimeError(message)


def get(url):
    with urllib.request.urlopen(url, timeout=0.8) as response:
        return json.load(response)


def wait_until(call, timeout=12):
    end = time.monotonic() + timeout
    while True:
        try:
            return call()
        except (OSError, ValueError, RuntimeError) as err:
            if time.monotonic() >= end:
                raise RuntimeError(f"readiness timeout: {err}") from err
            time.sleep(0.2)


def event(label, **fields):
    suffix = " ".join(f"{k}={v}" for k, v in fields.items())
    print(f"{datetime.now(timezone.utc).isoformat(timespec='milliseconds')} {label} {suffix}".rstrip(), flush=True)


def local_port():
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        return sock.getsockname()[1]


class ProcessNode:
    def __init__(self, name, work):
        self.name, self.work, self.port, self.proc = name, work, local_port(), None
        self.work.mkdir()
        self.url = f"http://127.0.0.1:{self.port}"

    def command(self, action, *flags):
        ret = sp.run([sys.executable, str(HERE / "service.py"), action,
                      "--db", str(self.work / "app.db"), *flags], capture_output=True)
        require(ret.returncode == 0, ret.stderr.decode().strip())
        return json.loads(ret.stdout) if ret.stdout else None

    def start(self):
        require(self.proc is None, "process node already started")
        with (self.work / "service.log").open("ab") as log:
            self.proc = sp.Popen([sys.executable, str(HERE / "service.py"), "serve",
                                 "--db", str(self.work / "app.db"), "--node", self.name,
                                 "--port", str(self.port)], stdout=log, stderr=log)
        wait_until(lambda: get(self.url + "/health"))

    def stop(self):
        if self.proc:
            if self.proc.poll() is None:
                self.proc.terminate()
                try:
                    self.proc.wait(timeout=5)
                except sp.TimeoutExpired:
                    self.proc.kill()
                    self.proc.wait()
            self.proc = None

    def snapshot(self, target):
        self.command("snapshot", "--file", str(target))

    def restore(self, source, replace=False):
        require(self.proc is None, "stop the node before restoring it")
        self.command("restore", "--file", str(source), *(["--replace-stopped"] if replace else []))


class SSHNode:
    def __init__(self, name, host, port, config):
        self.name, self.url = name, f"http://127.0.0.1:{port}"
        self.ssh = ["ssh", "-F", str(config), "-o", "BatchMode=yes", "-o", "ConnectTimeout=3", host]
        require(self.remote(["cat", "/etc/abc-recovery-lab"]).strip() == name.encode(),
                f"{name}: not a provisioned disposable lab node")

    def remote(self, args, data=None):
        result = sp.run([*self.ssh, shlex.join(args)], input=data,
                        capture_output=True, timeout=25)
        require(result.returncode == 0, f"{self.name}: {result.stderr.decode().strip()}")
        return result.stdout

    def command(self, action, *flags):
        result = self.remote(["sudo", "-n", "-u", "abc-recovery", "python3", VM_APP,
                              action, "--db", VM_DB, *flags])
        return json.loads(result) if result else None

    def service(self, action):
        self.remote(["sudo", "-n", "systemctl", action, UNIT])

    def start(self):
        self.service("start")
        wait_until(lambda: get(self.url + "/health"))

    def stop(self):
        self.service("stop")

    def snapshot(self, target):
        filename = f"{VM_STAGE}/controller-out.sqlite"
        self.remote(["sudo", "-n", "-u", "abc-recovery", "rm", "-f", filename])
        self.command("snapshot", "--file", filename)
        target.write_bytes(self.remote(["sudo", "-n", "-u", "abc-recovery", "cat", filename]))
        self.remote(["sudo", "-n", "-u", "abc-recovery", "rm", "-f", filename])

    def restore(self, source, replace=False):
        filename = f"{VM_STAGE}/controller-in.sqlite"
        self.remote(["sudo", "-n", "-u", "abc-recovery", "tee", filename], source.read_bytes())
        try:
            self.command("restore", "--file", filename, *(["--replace-stopped"] if replace else []))
        finally:
            self.remote(["sudo", "-n", "-u", "abc-recovery", "rm", "-f", filename])


class GatewayHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path not in {"/", "/health", "/orders"}:
            self.send_error(404)
            return
        with self.server.lock:
            node = self.server.node
        try:
            data = get(node.url + ("/orders" if self.path == "/" else self.path)) if node else None
        except (OSError, ValueError):
            data = None
        data, code = (data, 200) if data else ({"status": "unavailable"}, 503)
        if self.path == "/":
            title = "Recovery Lab | Orders" if code == 200 else "Recovery Lab | Service unavailable"
            status = escape(data.get("node", "Offline"))
            items = "".join(f"<li>{escape(row['id'])}</li>" for row in data.get("orders", []))
            body = (
                '<!doctype html><html lang="en"><meta charset="utf-8">'
                '<meta name="viewport" content="width=device-width,initial-scale=1">'
                f"<title>{title}</title><style>"
                "body{margin:0;background:#101928;color:#e8edf7;font:17px system-ui}"
                "main{max-width:48rem;margin:4rem auto;padding:2rem}"
                "article{background:#192841;border-radius:12px;padding:1.5rem}"
                "li{padding:.4rem}small{color:#9ed0e8}</style>"
                f"<main><small>ABC TECHNOLOGIES • DISASTER RECOVERY</small><h1>{title}</h1>"
                f"<article><p>Serving node: <strong>{status}</strong></p><ul>{items}</ul></article>"
                "<p>Demo data only. This dashboard is read-only.</p></main></html>"
            ).encode()
            content_type = "text/html; charset=utf-8"
        else:
            body = json.dumps(data).encode()
            content_type = "application/json"
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        pass


class Gateway:
    def __enter__(self):
        self.server = ThreadingHTTPServer(("127.0.0.1", 0), GatewayHandler)
        self.server.lock = threading.Lock()
        self.server.node = None
        self.url = f"http://127.0.0.1:{self.server.server_port}"
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        return self

    def activate(self, node, expected):
        health = get(node.url + "/health")
        payload = get(node.url + "/orders")
        require(health == {"node": node.name, "status": "ready"}, "candidate health failed")
        require(payload == {"node": node.name, "orders": expected}, "candidate data gate rejected")
        with self.server.lock:
            self.server.node = node

    def assert_traffic(self, node, expected):
        require(get(self.url + "/orders") == {"node": node.name, "orders": expected},
                "client did not get the expected node and authoritative records")
        with urllib.request.urlopen(self.url + "/", timeout=0.8) as response:
            html = response.read().decode()
            require(response.status == 200 and f"<strong>{escape(node.name)}</strong>" in html,
                    "customer-facing dashboard did not show the expected node")
            require(all(f"<li>{escape(row['id'])}</li>" in html for row in expected),
                    "customer-facing dashboard did not show the expected orders")

    def assert_down(self):
        try:
            get(self.url + "/health")
        except urllib.error.HTTPError as err:
            require(err.code == 503, f"expected 503, got {err.code}")
        else:
            raise RuntimeError("expected an observable outage (HTTP 503)")

    def __exit__(self, *_):
        self.server.shutdown()
        self.server.server_close()
        self.thread.join(timeout=2)


def run(primary, standby, work, mode, failure=None, reboot=None):
    with Gateway() as edge:
        event("DRILL_BEGIN", mode=mode, data="generated-only")
        primary.command("seed")
        one = primary.command("write", "--id", "order-001")
        two = primary.command("write", "--id", "order-002")
        last_protected = time.monotonic()
        expected = [one, two]
        primary.start()
        edge.activate(primary, expected)
        edge.assert_traffic(primary, expected)
        event("PRECHECK", backend="primary", http=200, orders=2)

        backup = work / "primary.sqlite"
        primary.snapshot(backup)
        event("BACKUP_CAPTURED", orders=2)
        lost = primary.command("write", "--id", "order-003")
        edge.assert_traffic(primary, expected + [lost])
        time.sleep(1)
        failure_at = time.monotonic()
        (failure or primary.stop)()
        edge.assert_down()
        event("ALERT", message="gateway_unavailable", http=503, injection=mode)
        event("DIAGNOSIS", cause="lab_primary_forced_offline", route="not_switched")

        standby.restore(backup)
        standby.start()
        try:
            edge.activate(standby, expected + [lost])
        except RuntimeError as err:
            require("data gate rejected" in str(err), str(err))
            event("NEGATIVE_CHECK", wrong_dataset="refused")
            edge.assert_down()
        else:
            raise RuntimeError("standby with unexpected data passed the gate")
        edge.activate(standby, expected)
        edge.assert_traffic(standby, expected)
        rto = time.monotonic() - failure_at
        rpo = failure_at - last_protected
        event("RECOVERY_VERIFIED", backend="standby", http=200, orders=2,
              missing_order="order-003", rto_s=f"{rto:.3f}", rpo_s=f"{rpo:.3f}")

        # The controlled demo writer is the only writer. Simulate a post-recovery
        # order recorded on the new source of truth before taking its snapshot.
        new = standby.command("write", "--id", "order-004")
        authoritative = [*expected, new]
        edge.assert_traffic(standby, authoritative)
        event("WRITE_FREEZE", reason="reconcile_before_failback")
        failback = work / "standby.sqlite"
        standby.snapshot(failback)
        if reboot:
            reboot()
        primary.stop()
        primary.command("checkpoint-stopped")
        primary.restore(failback, replace=True)
        primary.start()
        edge.activate(primary, authoritative)
        edge.assert_traffic(primary, authoritative)
        event("FAILBACK_VERIFIED", backend="primary", http=200, orders=3,
              protected_after_recovery="order-004", route="switched_after_checks")
        event("DRILL_RESULT", verdict="PASS", mode=mode)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--evidence", type=Path, help="write process service logs in a fresh directory")
    a = p.parse_args()
    with tempfile.TemporaryDirectory(prefix="abc-service-drill-") as root:
        work = Path(root).resolve()
        primary, standby = ProcessNode("primary", work / "primary"), ProcessNode("standby", work / "standby")
        try:
            run(primary, standby, work, "process-stop")
        finally:
            primary.stop()
            standby.stop()
            if a.evidence:
                a.evidence.mkdir(exist_ok=False)
                for node in [primary, standby]:
                    log = node.work / "service.log"
                    if log.exists():
                        (a.evidence / (node.name + ".txt")).write_bytes(log.read_bytes())


if __name__ == "__main__":
    main()
