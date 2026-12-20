# Kiga Ice-cream — Local Café POS, Billing & Table QR Ordering

A complete, production-ready, Petpooja-inspired local Café POS, Billing, Silent Thermal Printing, and Mobile-Data Table QR Ordering system built exclusively for **Kiga Ice-cream**.

- **100% Local Storage:** All data lives in a local SQLite database (`./data/kiga_pos.db`) on the café computer — zero cloud database required.
- **40-Day Auto-Expiry:** Transactional data (`orders`, `order_items`, `kot_logs`, `bills`) older than **40 days** is automatically deleted and permanently purged via `VACUUM` on **every server startup** and **every 24 hours**. Menu items, categories, and settings are preserved permanently.
- **Silent Thermal Printing (Zero Popup):** Raw ESC/POS output directly to **Retsol RTP-82UE** (80mm, 48 characters/line, auto paper cutter) over **USB (Windows Spooler)** or **Ethernet/LAN (TCP Port 9100)**.
- **Table QR Ordering over Mobile Data (4G/5G):** Real-time Socket.IO sync behind a named **Cloudflare Tunnel (`cloudflared`)** so customers scanning **Table 1–7** on their phones send orders straight to the POS screen with an instant audio chime and pulsing table badge.

---

## 1. Quick Start (Local Café Computer)

### Prerequisites
- **Node.js** v18 or newer (v20/v22 LTS recommended)
- **npm** (comes with Node.js)

### Development Mode (Hot Reload)
```bash
npm install
npm run dev
```
- **Staff POS Dashboard:** `http://localhost:5173`
- **Customer QR Ordering (Example Table 3):** `http://localhost:5173/order/3`
- **Backend API & Socket.IO:** `http://localhost:3001`

### Production Mode (Recommended for the Café Counter PC)
```bash
npm install
npm run build
npm start
```
Open **`http://localhost:3001`** on the café counter browser (Chrome/Edge in full-screen or kiosk mode).

### Windows One-Click Startup (`start-kiga-pos.bat`)
Double-click **`start-kiga-pos.bat`** in the project folder. It will automatically:
1. Install dependencies if `node_modules` is missing.
2. Build the frontend if `dist\index.html` is missing.
3. Start the local server on port `3001` and open the POS dashboard in your browser.

To auto-start on PC boot:
1. Press `Win + R`, type `shell:startup`, and press **Enter**.
2. Create a shortcut to `start-kiga-pos.bat` inside that Startup folder.

---

## 2. Setting Up the Retsol RTP-82UE (80mm Thermal Printer)

No browser print dialogs (`window.print()`) are ever used for receipts or KOTs. Every print button sends raw **ESC/POS** commands straight from Node.js to the printer with automatic paper cutting.

### Option A: USB Connection (Default — Windows Spooler RAW)
1. Install the official **Retsol RTP-82UE** Windows driver on the café PC.
2. Open **Windows Settings → Bluetooth & devices → Printers & scanners** and note the exact printer name (for example: `Retsol RTP-82UE`).
3. In the POS, go to **Settings → Thermal Printer**:
   - Connection Mode: **USB (Default)**
   - Windows Printer Name: enter the exact Windows name (e.g. `Retsol RTP-82UE`)
   - Line Width: `48` (standard for 80mm thermal paper)
   - Auto Paper Cutter: **Checked**
4. Click **Save Settings**, then click **Test Print**. The receipt should print silently and cut automatically.

### Option B: Ethernet / LAN Connection (TCP Port 9100)
1. Connect the Retsol RTP-82UE to your café router via Ethernet cable and print its self-test slip to find its static IP (e.g., `192.168.1.100`).
2. In the POS, go to **Settings → Thermal Printer**:
   - Connection Mode: **Ethernet / LAN**
   - Printer IP Address: `192.168.1.100`
   - Port: `9100`
3. Click **Save Settings**, then click **Test Print**.

> **Offline Preview:** Every KOT, Bill, Combined KOT+Bill, and Test Print also stores its exact 48-character thermal preview under **Settings → 80mm Thermal Preview** so staff can verify formatting even if the printer is turned off or unplugged.

---

## 3. Mobile-Data QR Ordering via Named Cloudflare Tunnel

Customers scanning Table 1–7 QR codes with their own **4G/5G mobile data** cannot reach `http://localhost:3001` or `192.168.x.x`. A free **named Cloudflare Tunnel (`cloudflared`)** gives your local PC a permanent HTTPS domain (e.g., `https://order.kigaicecream.in`) with **no port forwarding** and **zero router config**.

Express and Socket.IO are already configured with `trust proxy`, proper CORS, and WebSocket upgrades for Cloudflare Tunnel.

### One-Time Setup Steps
1. Add your domain (e.g., `kigaicecream.in`) to a free Cloudflare account.
2. Install `cloudflared` on the café Windows PC:
   ```powershell
   winget install --id Cloudflare.cloudflared
   ```
3. Authenticate with Cloudflare:
   ```powershell
   cloudflared tunnel login
   ```
4. Create a named tunnel:
   ```powershell
   cloudflared tunnel create kiga-pos
   ```
   Copy the generated **Tunnel UUID** (e.g., `a1b2c3d4-...`).
5. Create a DNS route pointing your subdomain to the tunnel:
   ```powershell
   cloudflared tunnel route dns kiga-pos order.kigaicecream.in
   ```
6. Create `C:\Users\<YourUser>\.cloudflared\config.yml`:
   ```yaml
   tunnel: a1b2c3d4-xxxx-xxxx-xxxx-xxxxxxxxxxxx
   credentials-file: C:\Users\<YourUser>\.cloudflared\a1b2c3d4-xxxx-xxxx-xxxx-xxxxxxxxxxxx.json

   ingress:
     - hostname: order.kigaicecream.in
       service: http://localhost:3001
     - service: http_status:404
   ```
7. Run the tunnel as a persistent Windows service (starts automatically on boot):
   ```powershell
   cloudflared service install
   ```
8. Open the POS **QR Codes** tab:
   - Enter `https://order.kigaicecream.in` in **Public Base URL**.
   - Click **Save & Regenerate QRs**.
   - The local-address warning banner disappears and all **7 printable QR stand cards** now point permanently to `https://order.kigaicecream.in/order/1` … `/order/7`.
   - Click **Print QR Stand Cards** (or download individual PNGs) and place them on Tables 1–7.

> **Outdoor Section:** Outdoor orders (`Outdoor 1`, `Outdoor 2`, etc.) are managed manually by staff using **+ New Outdoor Order** on the Tables screen. No QR codes are generated for outdoor seating.

---

## 4. Local SQLite Database & 40-Day Auto-Expiry

- **Database file path:** `./data/kiga_pos.db` (configurable via `DB_PATH` in `.env`).
- **Tables:**
  - *Auto-deleted after 40 days:* `orders`, `order_items`, `kot_logs`, `bills`
  - *Preserved permanently:* `menu_categories`, `menu_items`, `settings`
- **How expiry runs:**
  - Automatically on **every server startup** (`server/index.js`).
  - Automatically **every 24 hours** (daily `03:30 AM IST` via `node-cron` + 24-hour interval safety net).
  - Runs SQLite `VACUUM` immediately after deleting expired rows so deleted data vanishes and disk space is reclaimed.
  - Staff can also inspect DB size, row counts, and trigger cleanup manually from **Settings → Local SQLite Database**.

### Optional `.env` Configuration
Copy `.env.example` to `.env` if you want to customize defaults:
```env
PORT=3001
DB_PATH=./data/kiga_pos.db
PUBLIC_BASE_URL=https://order.kigaicecream.in
PRINTER_MODE=usb
PRINTER_WINDOWS_NAME=Retsol RTP-82UE
PRINTER_LAN_IP=192.168.1.100
PRINTER_LAN_PORT=9100
PRINTER_WIDTH=48
```

---

## 5. Pre-Loaded Menu Seed Data
On first startup, the app automatically seeds **all 21 menu sections** and **111 items** from the Kiga Ice-cream menu with exact `₹` pricing and quality notices (*"We proudly serve ice cream, not frozen desserts"*, *"We do not use analogue Paneer"*, *"We do not use cheese analogue"*, *"Each Scoop 50ML"*).

To force re-seed the default menu manually:
```bash
node server/seed.js --force
```

---

## 6. Standalone Windows Desktop App (`.exe` Installer)

**Kiga Ice-cream POS** is packaged with **Electron** and **electron-builder** into a standalone Windows NSIS installer — no browser, no separate terminal window, and no Node.js installation needed on the café PC.

- **Installer Output:** `dist/Kiga-POS-Setup.exe` (copy to a pen drive and run on Windows 10/11 64-bit).
- **What It Installs:**
  - Full-screen native **Kiga Ice-cream POS** desktop window (`F11` toggles borderless kiosk fullscreen; custom teal/amber app icon).
  - Embedded Express + Socket.IO + SQLite server inside the Electron main process (single-instance lock prevents duplicate servers on port `3001`).
  - Direct silent **Retsol RTP-82UE** ESC/POS thermal printing over USB (Windows Spooler RAW) or LAN (`IP:9100`).
  - 4-digit Staff PIN lock (default PIN: **`1234`**, changeable in **Settings → Staff POS 4-Digit PIN Lock**).
- **Permanent Database Location on Windows:** `%APPDATA%\Kiga Ice-cream POS\kiga_pos.db` (`app.getPath('userData')/kiga_pos.db`). Preserved across app updates and reinstalls while automatically running the **40-day expiry cleanup + `VACUUM`** on every startup and every 24 hours.
- **Rebuild the Installer:**
  - On Windows: `npm run dist`
  - On macOS (Apple Silicon): install ARM64 `makensis` (`brew install makensis`) and point `ELECTRON_BUILDER_NSIS_DIR` to a copy of the cached NSIS directory with `mac/makensis` wrapping `/opt/homebrew/opt/makensis/bin/makensis`.
  - Via CI: push to GitHub using [`.github/workflows/build-windows.yml`](.github/workflows/build-windows.yml).
