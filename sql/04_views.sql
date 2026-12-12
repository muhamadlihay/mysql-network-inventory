-- =====================================================
-- View: tampilan siap pakai untuk laporan
-- =====================================================
USE network_inventory;

CREATE OR REPLACE VIEW v_device_overview AS
SELECT d.device_id, d.hostname, t.type_name, d.vendor, d.model,
       l.name AS lokasi, d.status,
       (SELECT MAX(b.backup_date) FROM config_backups b WHERE b.device_id = d.device_id) AS backup_terakhir
FROM devices d
JOIN device_types t ON t.type_id = d.type_id
JOIN locations   l ON l.location_id = d.location_id;

CREATE OR REPLACE VIEW v_subnet_utilization AS
SELECT s.subnet_id, s.network_address, s.cidr, v.name AS vlan,
       POW(2, 32 - s.cidr) - 2 AS kapasitas_host,
       COUNT(a.assignment_id)  AS terpakai,
       ROUND(COUNT(a.assignment_id) / (POW(2, 32 - s.cidr) - 2) * 100, 1) AS persen_terpakai
FROM subnets s
LEFT JOIN vlans v          ON v.vlan_id = s.vlan_id
LEFT JOIN ip_assignments a ON a.subnet_id = s.subnet_id
GROUP BY s.subnet_id, s.network_address, s.cidr, v.name;

CREATE OR REPLACE VIEW v_vlan_ports AS
SELECT v.vlan_id, v.name AS vlan, d.hostname, i.name AS interface, i.status
FROM vlans v
JOIN interfaces i ON i.access_vlan = v.vlan_id
JOIN devices d    ON d.device_id = i.device_id;

-- Contoh pemakaian:
-- SELECT * FROM v_subnet_utilization WHERE persen_terpakai > 20;
-- SELECT * FROM v_device_overview WHERE backup_terakhir IS NULL;
