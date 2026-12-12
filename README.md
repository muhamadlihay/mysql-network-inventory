# Network Inventory & IPAM Database (MySQL)

Proyek database untuk mengelola **inventaris perangkat jaringan**, **VLAN**, **subnet**, **alokasi alamat IP (IPAM)**, **konfigurasi interface**, **backup konfigurasi**, dan **log perawatan**.
Dibuat untuk belajar merancang database relasional dengan studi kasus dunia jaringan.

> Semua data di repo ini fiktif (hanya untuk simulasi dan pembelajaran).

## Fitur
- 8 tabel relasional dengan primary key, foreign key, `UNIQUE`, `CHECK`, dan `ENUM`
- Pencatatan VLAN, subnet, interface (access/trunk/routed), dan alokasi IP
- Query JOIN, agregasi, subquery, window function, dan CTE rekursif
- Cek pemakaian subnet dan pencarian IP kosong
- 3 view untuk laporan, 2 stored procedure, dan 2 trigger
- Index dan contoh `EXPLAIN`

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

    LOCATIONS { int location_id PK
        string name
        string building
        int floor_no }
    DEVICE_TYPES { int type_id PK
        string type_name }
    DEVICES { int device_id PK
        string hostname
        int type_id FK
        int location_id FK
        string serial_number
        enum status }
    VLANS { int vlan_id PK
        string name }
    SUBNETS { int subnet_id PK
        string network_address
        int cidr
        int vlan_id FK }
    INTERFACES { int interface_id PK
        int device_id FK
        string name
        enum mode
        int access_vlan FK
        enum status }
    IP_ASSIGNMENTS { int assignment_id PK
        string ip_address
        int subnet_id FK
        int interface_id FK }
    CONFIG_BACKUPS { int backup_id PK
        int device_id FK
        date backup_date }
    MAINTENANCE_LOGS { int log_id PK
        int device_id FK
        date log_date }
```

## Struktur Repo
```
mysql-network-inventory/
├── README.md
├── sql/
│   ├── 01_schema.sql              # pembuatan database, tabel, index
│   ├── 02_seed_data.sql           # data contoh
│   ├── 03_queries.sql             # 11 query dari dasar sampai menengah
│   ├── 04_views.sql               # view laporan
│   └── 05_routines_triggers.sql   # stored procedure dan trigger
└── docs/
    └── (taruh screenshot hasil query di sini)
```

## Cara Menjalankan
Butuh MySQL 8.0+ (atau MariaDB 10.5+).
```bash
mysql -u root -p < sql/01_schema.sql
mysql -u root -p < sql/02_seed_data.sql
mysql -u root -p < sql/04_views.sql
mysql -u root -p < sql/05_routines_triggers.sql
mysql -u root -p < sql/03_queries.sql
```
Bisa juga dengan MySQL Workbench atau phpMyAdmin: buka file `.sql`, lalu jalankan berurutan 01 → 02 → 04 → 05 → 03.

## Contoh Query
**Pemakaian IP per subnet**
```sql
SELECT * FROM v_subnet_utilization ORDER BY persen_terpakai DESC;
```

**Perangkat yang backup-nya lebih dari 30 hari atau belum pernah**
```sql
CALL sp_devices_need_backup(30);
```

**Cari IP kosong pertama di subnet tertentu**
```sql
CALL sp_next_free_ip(1);
```

**Trigger validasi IP** menolak IP di luar subnet:
```sql
INSERT INTO ip_assignments (ip_address, subnet_id, assigned_to, assigned_at)
VALUES ('10.9.9.9', 1, 'Tes IP salah', CURDATE());
-- ERROR 1644: IP address berada di luar subnet yang dipilih
```

## Konsep yang Dipakai
| Konsep | Contoh di proyek |
|--------|------------------|
| Normalisasi | Lokasi, tipe perangkat, VLAN dipisah ke tabel sendiri |
| Constraint | `UNIQUE` pada hostname, serial number, dan IP; `CHECK` pada nomor VLAN dan CIDR |
| JOIN / LEFT JOIN | Perangkat + tipe + lokasi; VLAN tanpa port tetap tampil |
| Subquery / NOT EXISTS | Backup terakhir; perangkat yang belum pernah di-backup |
| Window function | `RANK()` untuk peringkat perangkat berdasarkan jumlah log |
| CTE rekursif | Mencari IP kosong dalam subnet |
| Trigger | Validasi IP dan pencatatan perubahan status otomatis |
| Index | Index pada `access_vlan`, `device_id + tanggal`, dan `subnet_id` |

## Hasil dan Dokumentasi

Berikut merupakan hasil implementasi dan pengujian database Network Inventory & IPAM menggunakan MySQL.

### 1. Struktur Tabel Database

Menampilkan tabel-tabel yang digunakan untuk mengelola inventaris perangkat jaringan, VLAN, subnet, interface, dan alokasi IP.

![Database Tables](docs/01_database_tables.png)

### 2. Query JOIN

Hasil penggabungan data perangkat, tipe perangkat, dan lokasi menggunakan INNER JOIN.

![Query JOIN](docs/02_query_join.png)

### 3. Subnet Utilization

Menampilkan laporan penggunaan alamat IP pada setiap subnet melalui database view.

![Subnet Utilization](docs/03_subnet_utilization.png)

### 4. Stored Procedure

Pengujian stored procedure untuk mencari perangkat yang membutuhkan backup konfigurasi.

![Stored Procedure](docs/04_stored_procedure.png)

### 5. Trigger Validation

Pengujian trigger untuk memvalidasi alamat IP agar sesuai dengan subnet yang dipilih.

![Trigger Validation](docs/05_trigger_validation.png)

### 6. Query Execution Plan

Menampilkan hasil analisis query menggunakan EXPLAIN untuk melihat informasi eksekusi dan penggunaan index.

![Query Explain](docs/06_query_explain.png)

## Rencana Pengembangan
- Tabel pengguna dan hak akses
- Pencarian IP kosong untuk subnet yang lebih besar dari /24
- Aplikasi web sederhana (Python/Flask) di atas database ini

## Penulis
Wah Muhamad Lihay – Teknik Informatika, Universitas Pamulang
