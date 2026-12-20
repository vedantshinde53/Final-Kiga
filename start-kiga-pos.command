#!/bin/bash
cd "$(dirname "$0")"

echo "========================================================"
echo "  Kiga Ice-cream - Local Cafe POS, Billing & QR Ordering"
echo "========================================================"

if ! command -v node >/dev/null 2>&1; then
  echo "[!] Node.js is not installed. Please install Node.js 24 LTS from https://nodejs.org"
  open "https://nodejs.org"
  read -p "Press Enter to close..."
  exit 1
fi

if [ ! -d "node_modules/express" ]; then
  echo "First-time setup: installing runtime packages (~10 seconds)..."
  npm install --omit=dev --no-audit --no-fund || { read -p "Install failed. Press Enter..."; exit 1; }
fi

(sleep 2 && open "http://localhost:3001") &
echo "Starting Kiga Ice-cream POS on http://localhost:3001 (Default PIN: 1234)..."
npm start
