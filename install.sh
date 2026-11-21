#!/bin/bash
set -e

echo "=== Настройка VPN-сервера (3x-ui + Docker) ==="

read -p "Введи домен (например, example.duckdns.org): " DOMAIN
read -p "Введи секретный путь для панели (например, MySecretPath123): " BASE_PATH

# 1. Включение BBR
if ! grep -q "net.ipv4.tcp_congestion_control=bbr" /etc/sysctl.conf; then
  echo "net.core.default_qdisc=fq" >> /etc/sysctl.conf
  echo "net.ipv4.tcp_congestion_control=bbr" >> /etc/sysctl.conf
  sysctl -p
fi

# 2. Установка Docker (если не установлен)
if ! command -v docker &> /dev/null; then
  curl -fsSL https://docker.com | sh
fi

# 3. Создание .env и настройка скрипта сертификатов
mkdir -p data
cat << ENVEOF > .env
DOMAIN=${DOMAIN}
XUI_WEB_BASE_PATH=${BASE_PATH}
ENVEOF

sed -i "s/nixadev.duckdns.org/${DOMAIN}/g" renew-cert.sh
chmod +x renew-cert.sh

# 4. Первичный выпуск сертификата (если его ещё нет в data/)
if [ ! -f data/fullchain.pem ]; then
  echo "Выпускаем SSL-сертификат для ${DOMAIN}..."
  docker run --rm -p 80:80 -v "$(pwd)/certbot:/etc/letsencrypt" certbot/certbot certonly --standalone -d "${DOMAIN}" --non-interactive --agree-tos --register-unsafely-without-email
  cp "certbot/live/${DOMAIN}/fullchain.pem" data/
  cp "certbot/live/${DOMAIN}/privkey.pem" data/
fi

# 5. Добавление автообновления сертификата в cron
(crontab -l 2>/dev/null | grep -v "renew-cert.sh"; echo "0 4 1 * * $(pwd)/renew-cert.sh >> /var/log/vpn-cert-renew.log 2>&1") | crontab -

# 6. Запуск контейнера
docker compose up -d

echo "=== Готово! Панель доступна по адресу: https://${DOMAIN}:2053/${BASE_PATH}/ ==="
