<div align="center">
  <img src="./assets/logo.png" alt="JRCN Enterprise Logo" width="140" />

  <h1>JRCN Enterprise — Cloud-Managed OpenWrt Piso WiFi (v4.0)</h1>
  <p><strong>Zero-Secret Provisioned, Hardware-Locked OpenWrt &amp; ImmortalWrt Piso WiFi Ecosystem with Anti-Lag CAKE QoS, Multi-ESP32 Coin Boxes &amp; EMV QR Ph Billing</strong></p>

  <p>
    <a href="https://pi-wi.jrjn.org/" target="_blank">
      <img src="https://img.shields.io/badge/Official_Website-0f2a5c?style=for-the-badge" alt="Official Website" />
    </a>
    <a href="https://pi-wi.jrjn.org/dashboard" target="_blank">
      <img src="https://img.shields.io/badge/Owner_Dashboard-1d4ed8?style=for-the-badge" alt="Owner Dashboard" />
    </a>
    <a href="https://pi-wi.jrjn.org/billing" target="_blank">
      <img src="https://img.shields.io/badge/EMV_QR_Ph_Billing-059669?style=for-the-badge" alt="EMV QR Ph Billing" />
    </a>
    <a href="https://pi-wi.jrjn.org/register" target="_blank">
      <img src="https://img.shields.io/badge/7--Day_Free_Trial-f59e0b?style=for-the-badge" alt="7-Day Free Trial" />
    </a>
  </p>

  <p>
    <img src="https://img.shields.io/badge/OpenWrt-25.12.6%2B-blue?style=flat-square" alt="OpenWrt 25.12.6+" />
    <img src="https://img.shields.io/badge/ImmortalWrt-Supported-brightgreen?style=flat-square" alt="ImmortalWrt" />
    <img src="https://img.shields.io/badge/Delivery-AES--256--CBC%20%2B%20HMAC--SHA256-0f2a5c?style=flat-square" alt="Encrypted Bundle" />
    <img src="https://img.shields.io/badge/QoS-CAKE%20Anti--Lag%20%2B%20Gaming%20Priority-7c3aed?style=flat-square" alt="CAKE QoS" />
  </p>
</div>

---

## Secure Installation (Zero-Secret Provisioning)

SSH into your **OpenWrt 25.12.6+** or **ImmortalWrt** router with an active WAN connection.

### Option A — Instant Install with a 1-Time Code (Recommended)
Generate a single-use **1-Time Install Code** (`JRCN-XXXX-XXXX`, valid for 15 minutes) inside your [Owner Dashboard](https://pi-wi.jrjn.org/dashboard) and run:

```sh
wget -qO- [https://raw.githubusercontent.com/skt12j/jrcn/main/install.sh](https://raw.githubusercontent.com/skt12j/jrcn/main/install.sh) | sh -s -- --code JRCN-XXXX-XXXX
```

### Option B — 6-Digit Device Pairing Mode
Run the installer directly to display a **6-digit Pairing Code** (`492-817`) and approve the router from your [Owner Dashboard](https://pi-wi.jrjn.org/dashboard):

```sh
wget -qO- [https://raw.githubusercontent.com/skt12j/jrcn/main/install.sh](https://raw.githubusercontent.com/skt12j/jrcn/main/install.sh) | sh
```

---

## Security Architecture (v4.0)

* **Zero Secrets in GitHub:** `install.sh` contains no static tokens, no salts, and no hashing formulas. Node IDs are computed strictly server-side using a private 256-bit HMAC secret.
* **Hardware Auto-Detection Gate:** Verifies genuine OpenWrt/ImmortalWrt hardware (`/tmp/sysinfo/board_name`, `uci`, `ubus`, `nft`, hardware MACs, RAM, and `/overlay` space) locally and server-side before authorizing any download.
* **Strict HTTPS + SHA-256 Integrity:** Enforces strict TLS certificate verification and validates the Stage-2 script's SHA-256 digest before execution.
* **Hardware-Bound Encrypted Flash Bundles:** Router files are encrypted per device (`AES-256-CBC` + `HMAC-SHA256` bound to the router's MACs, board name, and unique 256-bit `device_token`) into `/etc/jrcn/bundle.enc` and decrypted only into volatile `/tmp` RAM on boot—preventing cloning onto unauthorized hardware while still booting cleanly offline.
* **Hardened Portal & Admin:** Disables `/ubus` exposure on captive portal (`:80`) and local admin (`:5646`) `uhttpd` instances, isolates root SSH/LuCI strictly to LAN 1, and signs router-to-cloud API calls with replay-proof HMAC-SHA256 timestamps.

---

## Key Features

| Feature | Trial Edition (7 Days) | Paid Edition (Full Access) |
| :--- | :--- | :--- |
| **Time Mode & Data Mode** | Included (`nftables` byte counters) | Included (`nftables` byte counters) |
| **Bidirectional CAKE Anti-Lag QoS** | Default Cap (Request Access to Edit) | Full Download/Upload, Gaming Priority &amp; Anti-Greedy Caps |
| **Multi-ESP32 Coin Boxes** | Included (4-Digit IDs + Per-Box Revenue) | Included (Unlimited Boxes + Mark Collected) |
| **Portal Bottom Ad &amp; Promo GIFs** | Official JRCN Ad GIF (`/tmp` RAM) | Custom Owner Ad GIF + 3×/3× Smooth Carousel |
| **WISP Monthly Subscribers** | Locked | Unlimited + Palatandaan + Editable Expiry |
| **Live Telemetry &amp; Diagnostics** | Thermometer, CPU, Procs &amp; Live Logs | Full Live Inspector + Auto-Synced Password &amp; MAC Lock |

---

<details>
<summary><strong>Hardware &amp; Software Requirements</strong></summary>

- **Supported OS:** OpenWrt **25.12.6+** (recommended) or ImmortalWrt with `nftables` (`fw4`)
- **Internet:** Active WAN connection with valid system clock/TLS during provisioning
- **Hardware:** Minimum 64 MB RAM and 5 MB free `/overlay` flash space

</details>

---

<div align="center">
  <a href="https://pi-wi.jrjn.org/terms">Terms &amp; Conditions</a> &bull;
  <a href="https://pi-wi.jrjn.org/privacy">Privacy Policy</a> &bull;
  <a href="mailto:jrcn.enterprise@gmail.com">Contact Support</a>
  <br /><br />
  <sub>&copy; 2026 JRCN Enterprise &bull; Camalig, Albay, Philippines</sub>
</div>
