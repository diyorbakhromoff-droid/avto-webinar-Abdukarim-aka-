#!/usr/bin/env bash
# Bir marta, serverda root sifatida: GitHub Actions uchun alohida SSH kalit yaratadi.
# Bu kalit bilan serverga kirib bo'lmaydi va boshqa buyruq yuborib bo'lmaydi — faqat
# «git pull + deploy/deploy.sh» (authorized_keys dagi command=... va restrict).
# Qayta ishga tushirsa bo'ladi: eski deploy kaliti almashtiriladi.
set -euo pipefail

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
KEY="$HOME/.ssh/github_deploy"
AUTH="$HOME/.ssh/authorized_keys"
TAG="github-actions-deploy"

install -m 700 -d "$HOME/.ssh"
rm -f "$KEY" "$KEY.pub"
ssh-keygen -q -t ed25519 -N "" -C "$TAG" -f "$KEY"

touch "$AUTH"
{ grep -v "$TAG" "$AUTH" || true; \
  echo "command=\"cd $APP_DIR && git pull --ff-only && bash deploy/deploy.sh\",restrict $(cat "$KEY.pub")"; } > "$AUTH.new"
mv "$AUTH.new" "$AUTH"
chmod 600 "$AUTH"

if ! (cd "$APP_DIR" && GIT_TERMINAL_PROMPT=0 git fetch -q origin main); then
  echo "!! Diqqat: serverdagi kod GitHub'dan parolsiz yangilana olmayapti (repo yopiq bo'lsa, o'qish kaliti kerak)." >&2
fi

echo
echo "Tayyor. Endi GitHub → repo → Settings → Secrets and variables → Actions → «New repository secret»:"
echo
echo "  1) Name: DEPLOY_HOST     Secret: $(hostname -I | awk '{print $1}')"
echo "  2) Name: DEPLOY_SSH_KEY  Secret: pastdagi bitta uzun qatorning hammasi (chatga yubormang!)"
echo
base64 -w0 "$KEY"
echo
echo
echo "Kalit izi (GitHub Actions jurnalidagi «Kalit izi» bilan bir xil bo'lishi kerak): $(ssh-keygen -lf "$KEY.pub" | awk '{print $2}')"
