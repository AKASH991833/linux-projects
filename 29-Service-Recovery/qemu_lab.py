#!/usr/bin/env python3
"""Provision and run the same outage on two disposable QEMU cloud-image VMs."""

import argparse
import json
import os
from pathlib import Path
import re
import shlex
import subprocess as sp
import tempfile
import time

from drill import HERE, SSHNode, event, local_port, require, run


def wait_ssh(node, config, deadline=150):
    end = time.monotonic() + deadline
    while time.monotonic() < end:
        if sp.run(["ssh", "-F", str(config), "-o", "BatchMode=yes",
                   "-o", "ConnectTimeout=2", node, "true"], stdout=sp.DEVNULL,
                  stderr=sp.DEVNULL, check=False).returncode == 0:
            return
        time.sleep(1)
    raise RuntimeError(f"{node} SSH timeout; see QEMU serial and error logs")


class Guest:
    def __init__(self, args, work, name, key, ports):
        self.args, self.work, self.name, self.proc = args, work / name, name, None
        self.work.mkdir()
        self.ssh, self.http = ports
        (self.work / "meta-data").write_text(f"instance-id: abc-demo-{name}\nlocal-hostname: abc-{name}\n")
        (self.work / "user-data").write_text(
            "#cloud-config\nusers:\n  - name: labadmin\n"
            "    sudo: ALL=(ALL) NOPASSWD:ALL\n    lock_passwd: true\n    shell: /bin/bash\n"
            f"    ssh_authorized_keys:\n      - {key}\n"
            "ssh_pwauth: false\ndisable_root: true\npackage_update: false\npackage_upgrade: false\n"
        )
        self.env = os.environ.copy()
        if args.qemu_libdir:
            self.env["LD_LIBRARY_PATH"] = str(args.qemu_libdir)
        self.exec([args.genisoimage, "-quiet", "-output", "seed.iso", "-volid", "cidata",
                   "-joliet", "-rock", "meta-data", "user-data"])
        self.exec([args.qemu_img, "create", "-q", "-f", "qcow2", "-F", "qcow2",
                   "-b", str(args.image), "disk.qcow2"])

    def exec(self, command):
        sp.run(command, cwd=self.work, env=self.env, check=True)

    def boot(self):
        require(self.proc is None, f"{self.name}: QEMU already running")
        opts = [self.args.qemu, "-machine", "accel=tcg", "-m", str(self.args.ram),
                "-smp", "1", "-display", "none", "-vga", "none", "-monitor", "none",
                "-nic", f"user,model=virtio-net-pci,restrict=on,"
                        f"hostfwd=tcp:127.0.0.1:{self.ssh}-:22,"
                        f"hostfwd=tcp:127.0.0.1:{self.http}-:8080",
                "-drive", "file=disk.qcow2,if=virtio,format=qcow2",
                "-drive", "file=seed.iso,media=cdrom,readonly=on",
                "-serial", f"file:serial-{time.monotonic_ns()}.log"]
        if self.args.kernel:
            opts += ["-kernel", str(self.args.kernel), "-initrd", str(self.args.initrd),
                     "-append", "root=/dev/vda1 rw console=ttyS0,115200n8 panic=1"]
        if self.args.qemu_data:
            opts += ["-L", str(self.args.qemu_data)]
        if self.args.bios:
            opts += ["-bios", str(self.args.bios)]
        with (self.work / "qemu.stderr").open("ab") as log:
            self.proc = sp.Popen(opts, cwd=self.work, env=self.env, stdin=sp.DEVNULL,
                                 stdout=log, stderr=log)
        time.sleep(0.2)
        require(self.proc.poll() is None, f"{self.name}: QEMU exited; inspect qemu.stderr")

    def power_cut(self):
        require(self.proc is not None and self.proc.poll() is None,
                f"{self.name}: no live QEMU process to stop")
        self.proc.kill()
        self.proc.wait(timeout=8)
        self.proc = None

    def close(self):
        if self.proc and self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=8)
            except sp.TimeoutExpired:
                self.proc.kill()
                self.proc.wait()
        self.proc = None

    def hostkey(self):
        # Only fresh, private guests which this controller owns and has bound on
        # loopback. Not a key-verification fallback for a remote SSH connection.
        end = time.monotonic() + 150
        while time.monotonic() < end:
            if self.proc.poll() is not None:
                raise RuntimeError(f"{self.name}: QEMU exited during boot")
            res = sp.run(["ssh-keyscan", "-T", "2", "-p", str(self.ssh), "-t", "ed25519",
                          "127.0.0.1"], capture_output=True).stdout
            if b" ssh-ed25519 " in res:
                return res
            time.sleep(2)
        raise RuntimeError(f"{self.name}: SSH host key timeout")


def provision(args, work, guests, config):
    inventory = {"abc_recovery_lab": {"hosts": {g.name: {
        "ansible_host": "127.0.0.1", "ansible_port": g.ssh,
        "ansible_user": "labadmin", "abc_node": g.name,
        "abc_lab_disposable": True, "ansible_python_interpreter": "/usr/bin/python3",
    } for g in guests}}}
    (work / "inventory.yml").write_text(json.dumps(inventory))
    env = {**os.environ, "ANSIBLE_HOME": str(work / "ansible-home"),
           "ANSIBLE_NOCOLOR": "1", "ANSIBLE_HOST_KEY_CHECKING": "True",
           "ANSIBLE_SSH_CONTROL_PATH_DIR": str(config.parent / "cp"),
           "ANSIBLE_SSH_ARGS": "-C -o ControlMaster=no -o ControlPath=none -o ControlPersist=no",
           "ANSIBLE_PIPELINING": "True",
           "ANSIBLE_LOCAL_TEMP": str(work / "ansible-tmp")}
    for index in [1, 2]:
        cmd = [args.ansible, "-i", str(work / "inventory.yml"),
               "--ssh-common-args", "-F " + shlex.quote(str(config)),
               str(HERE / "ansible/site.yml"), "-e", "abc_lab_apply=true",
               "-e", "abc_lab_loopback_ssh=true"]
        result = sp.run(cmd, env=env, stdout=sp.PIPE, stderr=sp.STDOUT, text=True, timeout=160)
        (work / f"provision-{index}.txt").write_text(result.stdout)
        require(result.returncode == 0, f"Ansible run {index} failed; see provision-{index}.txt")
        for g in guests:
            recap = re.search(rf"^{g.name}\s+:\s+ok=\d+\s+changed=(\d+)\s+unreachable=0\s+failed=0",
                              result.stdout, re.M)
            require(recap is not None, f"missing successful recap: {g.name}")
            changes = int(recap[1])
            event("ANSIBLE_RECAP", node=g.name, run=index, changed=changes)
            if index == 2:
                require(changes == 0, f"second apply changed {g.name}")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--image", required=True, type=Path, help="trusted Debian 13 genericcloud qcow2")
    p.add_argument("--work", required=True, type=Path, help="fresh directory for disposable VM artifacts")
    p.add_argument("--ram", type=int, default=640, help="MB per guest")
    p.add_argument("--qemu", default="qemu-system-x86_64")
    p.add_argument("--qemu-img", default="qemu-img")
    p.add_argument("--genisoimage", default="genisoimage")
    p.add_argument("--ansible", default="ansible-playbook")
    p.add_argument("--qemu-data", type=Path)
    p.add_argument("--qemu-libdir", type=Path)
    p.add_argument("--bios", type=Path)
    p.add_argument("--kernel", type=Path, help="optional kernel from this exact cloud image")
    p.add_argument("--initrd", type=Path, help="matching initramfs for direct kernel boot")
    a = p.parse_args()
    if bool(a.kernel) != bool(a.initrd):
        p.error("--kernel and --initrd must be used together")
    if a.kernel:
        a.kernel = a.kernel.resolve(strict=True)
        a.initrd = a.initrd.resolve(strict=True)
    a.image = a.image.resolve(strict=True)
    work = a.work.resolve()
    require(" " not in str(work), "work path must not contain spaces")
    work.mkdir(mode=0o700, exist_ok=False)
    guests = []
    # SSH private key and trusted-host scratch never go in the evidence packet.
    with tempfile.TemporaryDirectory(prefix="abc-lab-ssh-") as scratch:
        keys = Path(scratch)
        sp.run(["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-f", str(keys / "local")],
               check=True)
        key = (keys / "local.pub").read_text().strip()
        ports = []
        while len(ports) < 4:
            port = local_port()
            if port not in ports:
                ports.append(port)
        try:
            guests = [Guest(a, work, name, key, ports[i:i+2])
                      for name, i in [("primary", 0), ("standby", 2)]]
            for g in guests:
                g.boot()
                event("VM_BOOT_REQUESTED", node=g.name, accelerator="tcg")
            known = keys / "known_hosts"
            known.write_bytes(b"".join(g.hostkey() for g in guests))
            config = keys / "ssh_config"
            config.write_text("".join(
                f"Host {g.name} 127.0.0.1\n"
                "  HostName 127.0.0.1\n"
                f"  Port {g.ssh}\n  User labadmin\n"
                f"  IdentityFile {keys / 'local'}\n  UserKnownHostsFile {known}\n"
                "  IdentitiesOnly yes\n  StrictHostKeyChecking yes\n"
                for g in guests
            ))
            for g in guests:
                wait_ssh(g.name, config)
                release = sp.check_output(["ssh", "-F", str(config), g.name,
                                           "sed -n 's/^PRETTY_NAME=//p' /etc/os-release"], text=True)
                event("VM_SSH_READY", node=g.name, distro=release.strip())
            provision(a, work, guests, config)
            def start_boot():
                guests[0].boot()
                wait_ssh("primary", config)
                event("VM_REBOOT_VERIFIED", node="primary", same_ssh_host_key="yes")
            run(SSHNode("primary", "primary", guests[0].http, config),
                SSHNode("standby", "standby", guests[1].http, config), work,
                "qemu-power-cut", guests[0].power_cut, start_boot)
        finally:
            for g in guests:
                g.close()


if __name__ == "__main__":
    main()
