# 3x-ui VPN Stack

Чистый Docker-стек для быстрого развёртывания и миграции `3x-ui` (VLESS Reality + XHTTP + Hysteria2) с BBR и автообновлением SSL-сертификатов Let's Encrypt.

## Миграция со старого сервера (в один клик)

1. В панели DNS (DuckDNS) направь домен на IP нового сервера.
2. Склонируй репозиторий и запусти скрипт миграции:
   ```bash
   git clone git@github.com:Fantom1901/vpn-stack.git ~/vpn && cd ~/vpn && ./migrate.sh
   ```
   *(Скрипт сам зайдёт по SSH на старый сервер, безопасно заберёт `x-ui.db` и `.env`, выпустит SSL-сертификат и поднимет контейнер).*

## Чистая установка с нуля

```bash
git clone git@github.com:Fantom1901/vpn-stack.git ~/vpn && cd ~/vpn && ./install.sh
```
