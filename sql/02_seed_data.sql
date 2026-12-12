-- =====================================================
-- Data contoh (fiktif). Tanggal dibuat relatif terhadap hari ini.
-- =====================================================
USE network_inventory;

INSERT INTO locations (name, building, floor_no) VALUES
('Ruang Server',      'Gedung A', 1),
('Lab Jaringan',      'Gedung A', 2),
('Lantai 1 - Kantor', 'Gedung B', 1),
('Lantai 2 - Kantor', 'Gedung B', 2);

INSERT INTO device_types (type_name) VALUES
('Router'), ('Switch'), ('Access Point'), ('Server'), ('Firewall');

INSERT INTO devices (hostname, type_id, location_id, vendor, model, serial_number, status, purchase_date) VALUES
('R-CORE-01', 1, 1, 'Cisco', 'ISR 4331',      'FDO2101A001', 'active',      '2023-02-10'),
('SW-CORE-01',2, 1, 'Cisco', 'Catalyst 2960', 'FOC2201B002', 'active',      '2022-11-05'),
('SW-ACC-01', 2, 3, 'Cisco', 'Catalyst 2960', 'FOC2201B003', 'active',      '2022-11-05'),
('SW-ACC-02', 2, 3, 'Cisco', 'Catalyst 2960', 'FOC2201B004', 'active',      '2022-11-05'),
('SW-ACC-03', 2, 4, 'Cisco', 'Catalyst 2960', 'FOC2201B005', 'maintenance', '2021-06-20'),
('SW-LAB-01', 2, 2, 'Cisco', 'Catalyst 2960', 'FOC1901B006', 'active',      '2019-08-15'),
('AP-LT1-01', 3, 3, 'TP-Link','EAP225',       'TPL2301C007', 'active',      '2023-05-01'),
('AP-LT2-01', 3, 4, 'TP-Link','EAP225',       'TPL2301C008', 'active',      '2023-05-01'),
('SRV-WEB-01',4, 1, 'Dell',  'PowerEdge R340','DEL2001D009','active',      '2021-03-12'),
('SRV-DB-01', 4, 1, 'Dell',  'PowerEdge R340','DEL2001D010','active',      '2021-03-12'),
('FW-EDGE-01',5, 1, 'Fortinet','FortiGate 60F','FGT2301E011','active',      '2023-01-18'),
('R-OLD-01',  1, 2, 'Cisco', 'ISR 1921',      'FDO1501A012', 'retired',     '2016-04-04');

INSERT INTO vlans (vlan_id, name, description) VALUES
(10, 'ADMIN',      'Jaringan staf administrasi'),
(20, 'STAFF',      'Jaringan karyawan umum'),
(30, 'SERVER',     'Jaringan server'),
(40, 'GUEST',      'Jaringan tamu / WiFi publik'),
(99, 'MANAGEMENT', 'Manajemen perangkat jaringan');

INSERT INTO subnets (network_address, cidr, gateway_ip, vlan_id, description) VALUES
('192.168.10.0', 24, '192.168.10.1', 10, 'Subnet ADMIN'),
('192.168.20.0', 24, '192.168.20.1', 20, 'Subnet STAFF'),
('192.168.30.0', 28, '192.168.30.1', 30, 'Subnet SERVER (kecil)'),
('192.168.40.0', 24, '192.168.40.1', 40, 'Subnet GUEST'),
('192.168.99.0', 27, '192.168.99.1', 99, 'Subnet MANAGEMENT');

INSERT INTO interfaces (device_id, name, mode, access_vlan, status, description) VALUES
(1,  'Gi0/0',   'routed', NULL, 'up',         'Uplink ke firewall'),
(1,  'Gi0/1',   'trunk',  NULL, 'up',         'Trunk ke SW-CORE-01'),
(2,  'Gi0/1',   'trunk',  NULL, 'up',         'Trunk ke R-CORE-01'),
(2,  'Gi0/2',   'trunk',  NULL, 'up',         'Trunk ke SW-ACC-01'),
(2,  'Gi0/3',   'trunk',  NULL, 'up',         'Trunk ke SW-ACC-02'),
(2,  'Fa0/1',   'access', 30,   'up',         'SRV-WEB-01'),
(2,  'Fa0/2',   'access', 30,   'up',         'SRV-DB-01'),
(3,  'Gi0/1',   'trunk',  NULL, 'up',         'Trunk ke SW-CORE-01'),
(3,  'Fa0/1',   'access', 10,   'up',         'PC Admin 1'),
(3,  'Fa0/2',   'access', 10,   'up',         'PC Admin 2'),
(3,  'Fa0/3',   'access', 20,   'up',         'PC Staff 1'),
(3,  'Fa0/4',   'access', 20,   'down',       'Tidak terpakai'),
(3,  'Fa0/5',   'access', 40,   'up',         'AP-LT1-01'),
(4,  'Gi0/1',   'trunk',  NULL, 'up',         'Trunk ke SW-CORE-01'),
(4,  'Fa0/1',   'access', 20,   'up',         'PC Staff 2'),
(4,  'Fa0/2',   'access', 20,   'down',       'Tidak terpakai'),
(5,  'Gi0/1',   'trunk',  NULL, 'down',       'Trunk (sedang maintenance)'),
(5,  'Fa0/1',   'access', 20,   'admin_down', 'Dinonaktifkan'),
(5,  'Fa0/2',   'access', 40,   'admin_down', 'AP-LT2-01'),
(6,  'Fa0/1',   'access', 10,   'up',         'PC Lab 1'),
(6,  'Fa0/2',   'access', 10,   'up',         'PC Lab 2'),
(11, 'wan1',    'routed', NULL, 'up',         'Koneksi ISP'),
(11, 'lan1',    'routed', NULL, 'up',         'Ke R-CORE-01');

INSERT INTO ip_assignments (ip_address, subnet_id, interface_id, assigned_to, assigned_at) VALUES
('192.168.10.1',  1, NULL, 'Gateway VLAN 10 (R-CORE-01)',  '2023-02-12'),
('192.168.10.11', 1, 9,    'PC Admin 1',                    '2023-03-01'),
('192.168.10.12', 1, 10,   'PC Admin 2',                    '2023-03-01'),
('192.168.20.1',  2, NULL, 'Gateway VLAN 20 (R-CORE-01)',  '2023-02-12'),
('192.168.20.21', 2, 11,   'PC Staff 1',                    '2023-03-05'),
('192.168.20.22', 2, 15,   'PC Staff 2',                    '2023-03-05'),
('192.168.30.1',  3, NULL, 'Gateway VLAN 30 (R-CORE-01)',  '2023-02-12'),
('192.168.30.2',  3, 6,    'SRV-WEB-01',                    '2023-02-20'),
('192.168.30.3',  3, 7,    'SRV-DB-01',                     '2023-02-20'),
('192.168.40.1',  4, NULL, 'Gateway VLAN 40 (R-CORE-01)',  '2023-02-12'),
('192.168.99.1',  5, NULL, 'Gateway VLAN 99',               '2023-02-12'),
('192.168.99.2',  5, NULL, 'SW-CORE-01 (management)',       '2023-02-12'),
('192.168.99.3',  5, NULL, 'SW-ACC-01 (management)',        '2023-02-12'),
('192.168.99.4',  5, NULL, 'SW-ACC-02 (management)',        '2023-02-12'),
('192.168.99.5',  5, NULL, 'SW-ACC-03 (management)',        '2023-02-12');

-- Backup konfigurasi (tanggal relatif)
INSERT INTO config_backups (device_id, backup_date, filename, notes) VALUES
(1,  DATE_SUB(CURDATE(), INTERVAL 5  DAY),  'R-CORE-01_latest.cfg',  'Backup rutin mingguan'),
(1,  DATE_SUB(CURDATE(), INTERVAL 35 DAY),  'R-CORE-01_prev.cfg',    'Backup rutin'),
(2,  DATE_SUB(CURDATE(), INTERVAL 5  DAY),  'SW-CORE-01_latest.cfg', 'Backup rutin mingguan'),
(3,  DATE_SUB(CURDATE(), INTERVAL 12 DAY),  'SW-ACC-01_latest.cfg',  'Setelah penambahan VLAN 40'),
(4,  DATE_SUB(CURDATE(), INTERVAL 95 DAY),  'SW-ACC-02_old.cfg',     'Belum diperbarui'),
(5,  DATE_SUB(CURDATE(), INTERVAL 20 DAY),  'SW-ACC-03_latest.cfg',  'Sebelum maintenance'),
(11, DATE_SUB(CURDATE(), INTERVAL 8  DAY),  'FW-EDGE-01_latest.cfg', 'Backup rutin');

INSERT INTO maintenance_logs (device_id, log_date, technician, description) VALUES
(1, DATE_SUB(CURDATE(), INTERVAL 60 DAY), 'Andi',  'Update firmware router'),
(2, DATE_SUB(CURDATE(), INTERVAL 45 DAY), 'Budi',  'Penambahan VLAN 40 (GUEST)'),
(3, DATE_SUB(CURDATE(), INTERVAL 30 DAY), 'Budi',  'Penggantian kabel patch port Fa0/4'),
(5, DATE_SUB(CURDATE(), INTERVAL 7  DAY), 'Citra', 'Port trunk Gi0/1 flapping, perangkat diperiksa'),
(5, DATE_SUB(CURDATE(), INTERVAL 6  DAY), 'Citra', 'Penggantian modul uplink'),
(9, DATE_SUB(CURDATE(), INTERVAL 90 DAY), 'Andi',  'Penambahan RAM server');
