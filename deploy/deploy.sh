#!/usr/bin/env bash
# Serverda, yangi kod olingandan keyin: konteynerlarni qayta yig'adi (migratsiyalar o'zi bajariladi)
# va API javob berayotganini tekshiradi. GitHub Actions deploy kaliti orqali chaqiriladi
# (deploy/setup-auto-deploy.sh), qo'lda ham ishlatsa bo'ladi: bash deploy/deploy.sh
set -euo pipefail
cd "$(dirname "$0")/.."

echo "== Versiya: $(git log --oneline -1)"
docker compose up -d --build

for _ in $(seq 1 45); do
  if docker compose exec -T api python -c \
      "import urllib.request; urllib.request.urlopen('http://localhost:8000/api/health', timeout=3)" >/dev/null 2>&1; then
    echo "== API ishlayapti"
    docker compose ps --format 'table {{.Service}}\t{{.Status}}'
    docker image prune -f >/dev/null   # eski yig'ilgan image'lar disk to'ldirmasin
    exit 0
  fi
  sleep 2
done

echo "!! API 90 soniyada javob bermadi" >&2
docker compose logs --tail 80 migrate api >&2
exit 1
