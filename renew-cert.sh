#!/bin/bash
cd /root/vpn || exit 1
docker compose down
docker run --rm -p 80:80 -v /root/vpn/certbot:/etc/letsencrypt certbot/certbot certonly --standalone -d nixadev.duckdns.org --non-interactive --agree-tos --register-unsafely-without-email --keep-until-expiring
if [ -f /root/vpn/certbot/live/nixadev.duckdns.org/fullchain.pem ]; then
  cp /root/vpn/certbot/live/nixadev.duckdns.org/fullchain.pem /root/vpn/data/
  cp /root/vpn/certbot/live/nixadev.duckdns.org/privkey.pem /root/vpn/data/
fi
docker compose up -d
