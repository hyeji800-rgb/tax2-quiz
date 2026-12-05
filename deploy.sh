#!/usr/bin/env bash
# 전산세무 2급 학습 앱 → GitHub Pages 발행/갱신
#   라이브: https://hyeji800-rgb.github.io/tax2-quiz/
#   방식: main·gh-pages 두 브랜치에 같은 내용 push (Pages 소스 = gh-pages root)
set -uo pipefail
OWNER="hyeji800-rgb"; REPO="tax2-quiz"; SLUG="$OWNER/$REPO"
URL="https://$OWNER.github.io/$REPO/"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FILES=(index.html README.md manifest.webmanifest logo-96.png icon-192.png icon-512.png icon-maskable-512.png apple-touch-icon.png favicon-32.png)
BUILD=$(grep -o 'app-build" content="[^"]*"' index.html | head -1 | sed 's/.*content="//;s/"//')
cd "$DIR" || exit 1
echo "== 0) 빌드: ${BUILD:-없음}"

echo "== 1) 저장소 확인/생성 =="
if ! gh api "repos/$SLUG" --jq '.full_name + " | private=" + (.private|tostring)' 2>/dev/null; then
  gh api -X POST /user/repos -f name="$REPO" -F private=false -f description="전산세무 2급 기출 학습 앱 (113~128회)" --jq '.full_name + " 생성"' || exit 2
  sleep 2
fi

echo "== 2) 커밋 =="
git rev-parse --git-dir >/dev/null 2>&1 || git init -q
git remote get-url origin >/dev/null 2>&1 || git remote add origin "https://github.com/$SLUG.git"
CUR=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo none)
if [ "$CUR" != "deploy-web" ]; then git checkout -q -b deploy-web 2>/dev/null || git checkout -q deploy-web; fi
git add -f "${FILES[@]}"
if ! git diff --cached --quiet; then
  git -c user.email="hyeji800@gmail.com" -c user.name="hyeji800-rgb" commit -q -m "전산세무 2급 학습 앱 ($BUILD)"
fi

echo "== 3) main / gh-pages push =="
git push -q --force-with-lease origin deploy-web:main 2>&1 | tail -2
git push -q --force-with-lease origin deploy-web:gh-pages 2>&1 | tail -2

echo "== 4) Pages 상태 =="
gh api "repos/$SLUG/pages" --jq '{status,html_url,source}' 2>&1 | head -3

echo "== 5) 라이브 확인 =="
LOCAL=$(md5sum index.html | cut -d' ' -f1)
for i in $(seq 1 24); do
  code=$(curl -s -o /tmp/tax2.html -w '%{http_code}' -m 20 "$URL" || echo 000)
  size=$(wc -c < /tmp/tax2.html 2>/dev/null || echo 0)
  live=$(md5sum /tmp/tax2.html 2>/dev/null | cut -d' ' -f1)
  echo "   $(date +%H:%M:%S) HTTP $code (${size}B) md5 $([ "$live" = "$LOCAL" ] && echo 일치 || echo 다름)"
  if [ "$code" = "200" ] && [ "$live" = "$LOCAL" ]; then echo "OK — $URL"; exit 0; fi
  sleep 10
done
echo "아직 반영 전 — Pages 빌드 확인:"
gh api "repos/$SLUG/pages/builds/latest" --jq '{status,error:.error.message}' 2>&1 | head -3
exit 1
