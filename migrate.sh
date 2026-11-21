#!/bin/bash
set -e

echo "=== Миграция VPN-сервера (3x-ui) со старого VPS ==="

read -p "IP или хост СТАРОГО сервера: " OLD_HOST < /dev/tty
read -p "SSH-порт старого сервера (обычно 22): " OLD_PORT < /dev/tty
OLD_PORT=${OLD_PORT:-22}
read -p "Пользователь старого сервера (обычно root): " OLD_USER < /dev/tty
OLD_USER=${OLD_USER:-root}
read -p "Твой домен (например, nixadev.duckdns.org): " DOMAIN < /dev/tty

# 1. Включение BBR
if ! grep -q "net.ipv4.tcp_congestion_control=bbr" /etc/sysctl.conf; then
  echo "net.core.default_qdisc=fq" >> /etc/sysctl.conf
  echo "net.ipv4.tcp_congestion_control=bbr" >> /etc/sysctl.conf
  sysctl -p
fi

# 2. Установка Docker (если ещё нет)
if ! command -v docker &> /dev/null; then
  curl -fsSL https://docker.com | sh
fi

mkdir -p ~/vpn/data
cd ~/vpn

# 3. Выкачиваем БД и .env со старого сервера (предварительно остановив контейнер для целостности SQLite)
echo "Подключаемся к ${OLD_USER}@${OLD_HOST} и забираем базу и конфиг..."
ssh -p "${OLD_PORT}" "${OLD_USER}@${OLD_HOST}" "cd ~/vpn && docker compose stop x-ui" || true
scp -P "${OLD_PORT}" "${OLD_USER}@${OLD_HOST}:~/vpn/data/x-ui.db" ~/vpn/data/x-ui.db
scp -P "${OLD_PORT}" "${OLD_USER}@${OLD_HOST}:~/vpn/.env" ~/vpn/.env || true

# Если .env не скачался, спросим путь панели вручную
if [ ! -f ~/vpn/.env ]; then
  read -p "Введи секретный путь для панели (XUI_WEB_BASE_PATH): " BASE_PATH < /dev/tty
  echo "XUI_WEB_BASE_PATH=${BASE_PATH}" > ~/vpn/.env
fi

# 4. Настраиваем скрипт автообновления сертификата и выпускаем свежий SSL под новый IP
sed -i "s/nixadev.duckdns.org/${DOMAIN}/g" renew-cert.sh
chmod +x renew-cert.sh

echo "Выпускаем SSL-сертификат для ${DOMAIN} (убедись, что DNS уже смотрит на этот сервер!)..."
docker run --rm -p 80:80 -v "$(pwd)/certbot:/etc/letsencrypt" certbot/certbot certonly --standalone -d "${DOMAIN}" --non-interactive --agree-tos --register-unsafely-without-email
cp "certbot/live/${DOMAIN}/fullchain.pem" data/
cp "certbot/live/${DOMAIN}/privkey.pem" data/

# 5. Ставим автообновление сертификата в cron
(crontab -l 2>/dev/null | grep -v "renew-cert.sh"; echo "0 4 1 * * /root/vpn/renew-cert.sh >> /var/log/vpn-cert-renew.log 2>&1") | crontab -

# 6. Запускаем 3x-ui
docker compose up -d

echo "=== Миграция завершена! Все протоколы, клиенты и настройки перенесены. ==="
