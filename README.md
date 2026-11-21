# 3x-ui VPN Stack

Чистый Docker-стек для быстрого развёртывания `3x-ui` (VLESS Reality + XHTTP + Hysteria2) с автоматическим выпуском и продлением SSL-сертификатов Let's Encrypt.

## Быстрое развёртывание на новом сервере

```bash
git clone https://github.com/Fantom1901/vpn-stack.git ~/vpn && cd ~/vpn && ./install.sh
```

## Восстановление из бэкапа

1. Скопируй сохранённый файл `x-ui.db` в папку `~/vpn/data/x-ui.db`.
2. Перезапусти контейнер:
   ```bash
   cd ~/vpn && docker compose restart
   ```
