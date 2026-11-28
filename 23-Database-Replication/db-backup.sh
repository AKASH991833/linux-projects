#!/bin/bash
mariadb-dump --single-transaction --databases shopdb | gzip > /srv/backups/db/shopdb-$(date +%F).sql.gz
