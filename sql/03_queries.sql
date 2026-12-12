-- =====================================================
-- Kumpulan query (dari dasar sampai menengah)
-- =====================================================
USE network_inventory;

-- 1. JOIN: daftar perangkat beserta tipe dan lokasinya
SELECT d.hostname, t.type_name, d.vendor, d.model, l.name AS lokasi, d.status
FROM devices d
JOIN device_types t ON t.type_id = d.type_id
JOIN locations   l ON l.location_id = d.location_id
ORDER BY t.type_name, d.hostname;

-- 2. GROUP BY: jumlah perangkat per tipe
SELECT t.type_name, COUNT(*) AS jumlah
FROM devices d
JOIN device_types t ON t.type_id = d.type_id
GROUP BY t.type_name
ORDER BY jumlah DESC;

-- 3. Interface yang bermasalah (tidak 'up'), lengkap dengan nama perangkat
SELECT d.hostname, i.name AS interface, i.status, i.description
FROM interfaces i
JOIN devices d ON d.device_id = i.device_id
WHERE i.status <> 'up'
ORDER BY d.hostname, i.name;

-- 4. LEFT JOIN: jumlah port access per VLAN (VLAN tanpa port tetap tampil)
SELECT v.vlan_id, v.name, COUNT(i.interface_id) AS jumlah_port_access
FROM vlans v
LEFT JOIN interfaces i ON i.access_vlan = v.vlan_id AND i.mode = 'access'
GROUP BY v.vlan_id, v.name
ORDER BY v.vlan_id;

-- 5. Pemakaian IP per subnet (kapasitas host = 2^(32-cidr) - 2)
SELECT s.network_address, s.cidr, v.name AS vlan,
       POW(2, 32 - s.cidr) - 2                    AS kapasitas_host,
       COUNT(a.assignment_id)                     AS terpakai,
       ROUND(COUNT(a.assignment_id) / (POW(2, 32 - s.cidr) - 2) * 100, 1) AS persen_terpakai
FROM subnets s
LEFT JOIN vlans v           ON v.vlan_id = s.vlan_id
LEFT JOIN ip_assignments a  ON a.subnet_id = s.subnet_id
GROUP BY s.subnet_id, s.network_address, s.cidr, v.name
ORDER BY persen_terpakai DESC;

-- 6. Subquery: perangkat yang backup terakhirnya lebih dari 30 hari lalu
SELECT d.hostname, b.terakhir_backup, DATEDIFF(CURDATE(), b.terakhir_backup) AS hari_lalu
FROM devices d
JOIN (SELECT device_id, MAX(backup_date) AS terakhir_backup
      FROM config_backups GROUP BY device_id) b ON b.device_id = d.device_id
WHERE b.terakhir_backup < DATE_SUB(CURDATE(), INTERVAL 30 DAY)
ORDER BY hari_lalu DESC;

-- 7. NOT EXISTS: perangkat aktif yang belum pernah di-backup
SELECT d.hostname, d.model
FROM devices d
WHERE d.status <> 'retired'
  AND NOT EXISTS (SELECT 1 FROM config_backups b WHERE b.device_id = d.device_id);

-- 8. Window function: peringkat perangkat berdasarkan jumlah catatan maintenance
SELECT d.hostname,
       COUNT(m.log_id) AS jumlah_log,
       RANK() OVER (ORDER BY COUNT(m.log_id) DESC) AS peringkat
FROM devices d
LEFT JOIN maintenance_logs m ON m.device_id = d.device_id
GROUP BY d.device_id, d.hostname
ORDER BY peringkat, d.hostname;

-- 9. Validasi data: IP yang tidak berada di dalam subnet-nya (hasil harus 0 baris)
SELECT a.ip_address, s.network_address, s.cidr
FROM ip_assignments a
JOIN subnets s ON s.subnet_id = a.subnet_id
WHERE (INET_ATON(a.ip_address) & ((0xFFFFFFFF << (32 - s.cidr)) & 0xFFFFFFFF))
      <> INET_ATON(s.network_address);

-- 10. CTE rekursif: daftar 5 IP host pertama yang masih kosong di subnet 192.168.10.0/24
WITH RECURSIVE host_ke (n) AS (
    SELECT 1 UNION ALL SELECT n + 1 FROM host_ke WHERE n < 254
)
SELECT INET_NTOA(INET_ATON(s.network_address) + h.n) AS ip_kosong
FROM subnets s
JOIN host_ke h
LEFT JOIN ip_assignments a
       ON a.ip_address = INET_NTOA(INET_ATON(s.network_address) + h.n)
WHERE s.network_address = '192.168.10.0' AND s.cidr = 24
  AND a.assignment_id IS NULL
ORDER BY h.n
LIMIT 5;

-- 11. EXPLAIN: cek apakah index dipakai untuk mencari port per VLAN
EXPLAIN SELECT * FROM interfaces WHERE access_vlan = 20;
