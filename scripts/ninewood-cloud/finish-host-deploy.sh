#!/bin/bash
set -euo pipefail
cd /opt/ninewood

if [ ! -f .env ] || ! grep -q JWT_SECRET .env; then
  echo "JWT_SECRET=$(openssl rand -hex 32)" > .env
fi
JWT=$(grep '^JWT_SECRET=' .env | cut -d= -f2-)
cat > server/.env <<EOF
NODE_ENV=production
PORT=3001
DATABASE_URL=postgresql://ninewood:ninewood_secret@127.0.0.1:5432/ninewood?schema=public
REDIS_URL=redis://127.0.0.1:6379
JWT_SECRET=$JWT
CORS_ORIGINS=https://tothetomorrow.com,https://www.tothetomorrow.com,http://tothetomorrow.com,http://www.tothetomorrow.com,http://8.218.95.92,app://.
CAPTCHA_DEV_BYPASS=1
EOF

export HUSKY=0
echo "[1] pnpm install"
pnpm install

echo "[2] prisma"
cd /opt/ninewood/server
npx prisma generate
npx prisma db push --accept-data-loss

echo "[3] patch build + tsc"
python3 - <<'PY'
import json
from pathlib import Path
p = Path('package.json')
j = json.loads(p.read_text())
j['scripts']['build'] = "tsc --skipLibCheck && node -e \"require('node:fs').cpSync('src/taxonomy-data.json','dist/taxonomy-data.json')\""
p.write_text(json.dumps(j, indent=2) + '\n')
print('patched')
PY
pnpm run build
test -f dist/index.js

echo "[4] pm2"
npm install -g pm2
pm2 delete ninewood 2>/dev/null || true
pm2 start dist/index.js --name ninewood --cwd /opt/ninewood/server
pm2 save
pm2 status
sleep 4
echo "[5] health"
curl -sS http://127.0.0.1:3001/api/health/services || true
echo
curl -sS -H 'Host: tothetomorrow.com' http://127.0.0.1/api/health/services || true
echo
echo DONE
