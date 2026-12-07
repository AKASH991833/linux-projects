#!/usr/bin/env python3
"""Read-only Northwind lab API and SQLite maintenance commands (stdlib only)."""

import argparse
from contextlib import closing
import json
import logging
import os
from pathlib import Path
import re
import sqlite3
import tempfile
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

ID = re.compile(r"^[a-z0-9][a-z0-9-]{0,39}$")


def ro(path):
    return sqlite3.connect(path.absolute().as_uri() + "?mode=ro", uri=True, timeout=2)


def seed(path):
    path.parent.mkdir(parents=True, exist_ok=True)
    with closing(sqlite3.connect(path)) as conn, conn:
        conn.execute("PRAGMA journal_mode=WAL")
        conn.execute("CREATE TABLE IF NOT EXISTS orders (id TEXT PRIMARY KEY, created_ns INTEGER NOT NULL)")


def rows(path):
    with closing(ro(path)) as conn:
        return [{"id": oid, "created_ns": ns} for oid, ns in
                conn.execute("SELECT id, created_ns FROM orders ORDER BY id")]


def write(path, order):
    if not ID.fullmatch(order):
        raise ValueError("invalid order ID")
    with closing(sqlite3.connect(path, timeout=2)) as conn, conn:
        ts = time.time_ns()
        conn.execute("INSERT INTO orders VALUES (?, ?)", (order, ts))
    return {"id": order, "created_ns": ts}


def require_no_sidecars(target):
    for suffix in ("-wal", "-shm", "-journal"):
        if os.path.lexists(str(target) + suffix):
            raise ValueError("destination may be live or have leftover SQLite journals; "
                             "stop the service and use a clean destination")


def copy_db(source, target, replace=False):
    """Publish only an integrity-checked copy, without touching a live DB."""
    if source.resolve() == target.resolve():
        raise ValueError("source and destination must differ")
    if target.is_symlink():
        raise ValueError("destination is a symlink")
    if target.exists() and not replace:
        raise ValueError("destination exists")
    if target.parent.resolve() != target.parent.absolute():
        raise ValueError("destination parent must be a physical path")
    require_no_sidecars(target)
    fd, f = tempfile.mkstemp(prefix=".recovery-", dir=target.parent)
    os.close(fd)
    tmp = Path(f)
    try:
        with closing(ro(source)) as src, closing(sqlite3.connect(tmp)) as dest:
            src.backup(dest, sleep=0.05)
            if dest.execute("PRAGMA integrity_check").fetchall() != [("ok",)]:
                raise ValueError("database integrity check failed")
            dest.execute("SELECT id, created_ns FROM orders LIMIT 1").fetchall()
            dest.execute("PRAGMA journal_mode=DELETE")
        with tmp.open("rb") as handle:
            os.fsync(handle.fileno())
        require_no_sidecars(target)
        if replace:
            os.replace(tmp, target)
        else:
            os.link(tmp, target)  # fails atomically when destination exists
        dir_fd = os.open(target.parent, os.O_RDONLY | os.O_DIRECTORY)
        try:
            os.fsync(dir_fd)
        finally:
            os.close(dir_fd)
    finally:
        tmp.unlink(missing_ok=True)


class API(BaseHTTPRequestHandler):
    def send_data(self, status, data):
        body = json.dumps(data, sort_keys=True).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        route = urlsplit(self.path).path
        if route not in {"/", "/health", "/orders"}:
            self.send_data(404, {"error": "not found"})
            return
        try:
            if route == "/orders":
                data = {"node": self.server.node, "orders": rows(self.server.db)}
            else:
                with closing(ro(self.server.db)) as conn:
                    conn.execute("SELECT id FROM orders LIMIT 1").fetchall()
                data = {"node": self.server.node, "status": "ready"}
            self.send_data(200, data)
        except sqlite3.Error:
            logging.warning("database not ready")
            self.send_data(503, {"status": "unavailable"})

    def log_message(self, fmt, *args):
        logging.info(fmt, *args)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    sub = p.add_subparsers(dest="cmd", required=True)
    for name in ["seed", "write", "inspect", "snapshot", "restore", "checkpoint-stopped", "serve"]:
        cmd = sub.add_parser(name)
        cmd.add_argument("--db", type=Path, required=True)
        if name == "write":
            cmd.add_argument("--id", required=True)
        if name in {"snapshot", "restore"}:
            cmd.add_argument("--file", type=Path, required=True)
        if name == "restore":
            cmd.add_argument("--replace-stopped", action="store_true")
        if name == "serve":
            cmd.add_argument("--host", default="127.0.0.1")
            cmd.add_argument("--port", type=int, default=8080)
            cmd.add_argument("--node", choices=["primary", "standby"], required=True)
    a = p.parse_args()
    os.umask(0o077)
    try:
        if a.cmd == "seed":
            seed(a.db)
        elif a.cmd == "write":
            print(json.dumps(write(a.db, a.id)))
        elif a.cmd == "inspect":
            print(json.dumps(rows(a.db)))
        elif a.cmd == "snapshot":
            copy_db(a.db, a.file)
        elif a.cmd == "restore":
            copy_db(a.file, a.db, a.replace_stopped)
        elif a.cmd == "checkpoint-stopped":
            if not a.db.is_file():
                raise ValueError("no database to checkpoint")
            with closing(sqlite3.connect(a.db, timeout=2)) as conn:
                if conn.execute("PRAGMA wal_checkpoint(TRUNCATE)").fetchone()[0] != 0:
                    raise ValueError("WAL checkpoint busy; verify all writers are stopped")
        else:
            logging.basicConfig(level=logging.INFO, format="%(asctime)s %(message)s")
            with ThreadingHTTPServer((a.host, a.port), API) as server:
                server.db, server.node = a.db, a.node
                logging.info("HTTP ready to accept connections on %s:%s (%s)", *server.server_address, a.node)
                server.serve_forever()
    except (OSError, sqlite3.Error, ValueError) as err:
        p.exit(status=1, message=f"ERROR: {err}\n")


if __name__ == "__main__":
    main()
