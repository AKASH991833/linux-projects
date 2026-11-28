# SOP: New employee account

**Input needed:** username, full name, department, whether IT (sudo).

1. Create the account with the standard script:

   ```bash
   sudo ~/linux-projects/07-Automation-Monitoring/scripts/user-onboard.sh \
       <username> "<Full Name>" <department> [--sudo]
   ```

2. Allow SSH:

   ```bash
   sudo usermod -aG sshusers <username>
   ```

3. Ask the employee for their PUBLIC key (id_ed25519.pub) and install it:

   ```bash
   sudo bash -c 'cat >> /home/<username>/.ssh/authorized_keys' < id_ed25519.pub
   ```

4. Hand over the first password from the script output by phone or in
   person. Never in chat or email. It expires at first login.

5. Add them to the department's Samba access (they already inherit the
   group; just verify): `sudo smbpasswd -a <username>`

**You know it worked when:** the employee SSHes in, is forced to set a new
password, and can list their department folder but not others:

```bash
sudo -u <username> ls /srv/company-data/<department>
```
