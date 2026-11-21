# 3x-ui VPN Stack

Docker-стек для быстрого развёртывания или миграции `3x-ui` (VLESS Reality + XHTTP + Hysteria2) с BBR и автообновлением SSL-сертификатов Let's Encrypt.

## Установка или миграция на новый сервер

1. Направь домен в DuckDNS на IP нового сервера.
2. Запусти установщик:
   ```bash
   git clone git@github.com:Fantom1901/vpn-stack.git ~/vpn && cd ~/vpn && ./install.sh
   ```
   Скрипт спросит, нужно ли перенести базу `x-ui.db` со старого сервера по SSH, или развернёт чистый инстанс.
