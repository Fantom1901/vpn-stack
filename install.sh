#!/bin/bash
set -e

echo "=== Развёртывание VPN-сервера (3x-ui + Docker) ==="

read -rp "Перенести базу и настройки со старого сервера по SSH? (y/n): " DO_MIGRATE < /dev/tty
read -rp "Твой домен (например, nixadev.duckdns.org): " DOMAIN < /dev/tty

# 1. Включение BBR
if ! grep -q "net.ipv4.tcp_congestion_control=bbr" /etc/sysctl.conf; then
  echo "net.core.default_qdisc=fq" >> /etc/sysctl.conf
  echo "net.ipv4.tcp_congestion_control=bbr" >> /etc/sysctl.conf
  sysctl -p
fi

# 2. Установка Docker (если не установлен)
if ! command -v docker &> /dev/null; then
  curl -fsSL https://get.docker.com | sh
fi

mkdir -p ~/vpn/data
cd ~/vpn

# 3. Миграция или чистая настройка
if [[ "$DO_MIGRATE" =~ ^[Yy]$ ]]; then
  read -rp "IP или хост старого сервера: " OLD_HOST < /dev/tty
  read -rp "SSH-порт старого сервера (по умолчанию 22): " OLD_PORT < /dev/tty
  OLD_PORT=${OLD_PORT:-22}
  read -rp "Пользователь (по умолчанию root): " OLD_USER < /dev/tty
  OLD_USER=${OLD_USER:-root}

  echo "Останавливаем старый x-ui и забираем x-ui.db и .env..."
  ssh -o StrictHostKeyChecking=accept-new -p "${OLD_PORT}" "${OLD_USER}@${OLD_HOST}" "cd ~/vpn && docker compose stop x-ui" || true
  scp -o StrictHostKeyChecking=accept-new -P "${OLD_PORT}" "${OLD_USER}@${OLD_HOST}:~/vpn/data/x-ui.db" ~/vpn/data/x-ui.db
  scp -o StrictHostKeyChecking=accept-new -P "${OLD_PORT}" "${OLD_USER}@${OLD_HOST}:~/vpn/.env" ~/vpn/.env || true
fi

if [ ! -f ~/vpn/.env ]; then
  read -rp "Введи секретный путь для панели (XUI_WEB_BASE_PATH): " BASE_PATH < /dev/tty
  cat << ENVEOF > ~/vpn/.env
DOMAIN=${DOMAIN}
XUI_WEB_BASE_PATH=${BASE_PATH}
ENVEOF
fi

# shellcheck source=/dev/null
source ~/vpn/.env

# 4. Настройка автообновления сертификата и выпуск SSL
sed -i "s/nixadev.duckdns.org/${DOMAIN}/g" renew-cert.sh
chmod +x renew-cert.sh

if [ ! -f data/fullchain.pem ]; then
  echo "Выпускаем SSL-сертификат для ${DOMAIN}..."
  docker run --rm -p 80:80 -v "$(pwd)/certbot:/etc/letsencrypt" certbot/certbot certonly --standalone -d "${DOMAIN}" --non-interactive --agree-tos --register-unsafely-without-email
  cp "certbot/live/${DOMAIN}/fullchain.pem" data/
  cp "certbot/live/${DOMAIN}/privkey.pem" data/
fi

(crontab -l 2>/dev/null | grep -v "renew-cert.sh"; echo "0 4 1 * * /root/vpn/renew-cert.sh >> /var/log/vpn-cert-renew.log 2>&1") | crontab -

# 5. Запуск контейнера
docker compose up -d

echo "=== Готово! Панель доступна по адресу: https://${DOMAIN}:8443/${XUI_WEB_BASE_PATH}/ ==="
