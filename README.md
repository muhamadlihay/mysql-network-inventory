# Network Inventory & IPAM (MySQL + Flask)

Database MySQL untuk mengelola **inventaris perangkat jaringan**, **VLAN**, **subnet**, **alokasi alamat IP (IPAM)**, **backup konfigurasi**, dan **log maintenance**, lengkap dengan aplikasi web Flask yang terhubung langsung ke database.

> Proyek pembelajaran. Semua data bersifat fiktif.

**Etalase statis:** buka `index.html` atau halaman GitHub Pages repo ini.

## Tampilan Aplikasi

| Dashboard | Perangkat |
|---|---|
| ![Dashboard](docs/dashboard.png) | ![Perangkat](docs/perangkat.png) |

| Alokasi IP | Validasi oleh trigger MySQL |
|---|---|
| ![Alokasi IP](docs/alokasi-ip.png) | ![Trigger menolak IP](docs/trigger-error.png) |

## Fitur
- **Database:** 9 tabel relasional (PK, FK, `UNIQUE`, `CHECK`, `ENUM`), 3 view, 2 stored procedure, 2 trigger, dan index
- **Dashboard:** ringkasan perangkat, pemakaian IP per subnet, dan port access per VLAN
- **Perangkat:** pencarian dan filter berdasarkan tipe dan status
- **Alokasi IP:** tambah alokasi dengan tiga lapis validasi, dan cari IP kosong lewat stored procedure `sp_next_free_ip`

## Teknologi
MySQL 8 / MariaDB 10.5+, Python 3, Flask, PyMySQL, python-dotenv, HTML dan CSS (template Jinja).

## Diagram ERD
```mermaid
erDiagram
    LOCATIONS ||--o{ DEVICES : "menempatkan"
    DEVICE_TYPES ||--o{ DEVICES : "mengelompokkan"
    DEVICES ||--o{ INTERFACES : "memiliki"
    DEVICES ||--o{ CONFIG_BACKUPS : "dibackup"
    DEVICES ||--o{ MAINTENANCE_LOGS : "dicatat"
    VLANS ||--o{ INTERFACES : "access_vlan"
    VLANS ||--o{ SUBNETS : "memetakan"
    SUBNETS ||--o{ IP_ASSIGNMENTS : "berisi"
    INTERFACES ||--o{ IP_ASSIGNMENTS : "memakai"
```

## Struktur Repo
```
mysql-network-inventory/
├── index.html            # etalase statis (GitHub Pages)
├── sql/                  # skema, data contoh, query, view, procedure, trigger
├── app/                  # aplikasi Flask
│   ├── app.py
│   ├── requirements.txt
│   ├── .env.example
│   └── templates/
└── docs/                 # screenshot
```

## Cara Menjalankan

**1. Siapkan database** (MySQL atau MariaDB berjalan). Jalankan berurutan:
```bash
mysql -u root -p < sql/01_schema.sql
mysql -u root -p < sql/02_seed_data.sql
mysql -u root -p < sql/04_views.sql
mysql -u root -p < sql/05_routines_triggers.sql
```

**2. Buat user khusus aplikasi** (hak akses terbatas):
```sql
CREATE USER 'inventory_app'@'localhost' IDENTIFIED BY 'GantiPasswordIni';
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON network_inventory.* TO 'inventory_app'@'localhost';
FLUSH PRIVILEGES;
```

**3. Jalankan aplikasi:**
```bash
cd app
python -m venv venv
venv\Scripts\activate          # Windows (Mac/Linux: source venv/bin/activate)
pip install -r requirements.txt
copy .env.example .env         # lalu isi password dan SECRET_KEY di .env
python app.py
```
Buka http://127.0.0.1:5000

## Keamanan yang Diterapkan
- **Query berparameter** (`%s`) di semua query, sehingga aman dari SQL injection
- **Least privilege:** aplikasi memakai user MySQL khusus, bukan `root`
- **Rahasia di `.env`** yang tidak ikut ke Git (`.gitignore`), hanya `.env.example` yang dipublikasikan
- **Escape otomatis** pada template Jinja untuk mencegah XSS
- **Validasi berlapis** pada alokasi IP:
  1. Python memeriksa format alamat IP
  2. Constraint `UNIQUE` mencegah IP kembar
  3. Trigger `trg_ip_validate` menolak IP di luar subnet yang dipilih

## Konsep yang Dipakai
Normalisasi, JOIN dan LEFT JOIN, subquery, window function (`RANK`), CTE rekursif, view, stored procedure, trigger, index dan `EXPLAIN`, pola Post/Redirect/Get, pola template induk di Jinja.

## Keterbatasan
- Aplikasi dirancang untuk belajar dan dijalankan lokal, belum untuk produksi (belum ada login pengguna)
- `sp_next_free_ip` mengandalkan IP gateway yang sudah tercatat di tabel alokasi
- Pencarian IP kosong baru mendukung subnet sampai /24

## Rencana Pengembangan
- Login dan peran pengguna
- Tombol edit dan hapus alokasi
- Halaman detail perangkat (interface, riwayat backup, log maintenance)

## Penulis
Wah Muhamad Lihay, Teknik Informatika, Universitas Pamulang
