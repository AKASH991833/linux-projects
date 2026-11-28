# 12 - Docker Basics

## Goal

Run the same ABC web stack in containers, and understand images, containers,
volumes and networks well enough to answer interview questions.

## Install on Rocky 9

```bash
sudo dnf install -y dnf-plugins-core
sudo dnf config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
sudo systemctl enable --now docker
sudo usermod -aG docker sysadmin     # re-login to pick up the group
```

## The 30-second mental model

- **image**: the read-only template (nginx:stable)
- **container**: a running instance of an image
- **volume**: data that survives container deletion (db_data below)
- **network**: private LAN between containers

## Run the stack

[docker-compose.yml](docker-compose.yml) runs Nginx serving the website and
MariaDB with its data in a named volume and the DB password in a secrets file:

```bash
echo 'change-me-lab-only' > db_password.txt   # never commit this file
mkdir -p website && echo '<h1>ABC Technologies</h1>' > website/index.html
docker compose up -d
docker compose ps
curl localhost:8080
```

## Commands that answer 90% of interviews

```bash
docker images                       # images present
docker ps -a                        # containers, running and stopped
docker logs web                     # what is the app saying
docker exec -it web bash            # shell inside a container
docker volume ls                    # where data lives
docker compose down                 # stop and remove containers (data survives in the volume)
docker compose down -v              # ...this one deletes the volume too
```

## Why this matters for a sysadmin

Containers do not replace the rest of this project: backups, monitoring,
firewalls, log management and patching all still apply, Docker just changes
where the app lives. Compose files are also how small companies actually ship
internal tools, so reading this one is a practical skill.
