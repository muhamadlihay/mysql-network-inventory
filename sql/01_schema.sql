-- =====================================================
-- Network Inventory & IPAM - Skema Database (MySQL 8 / MariaDB 10.5+)
-- =====================================================
DROP DATABASE IF EXISTS network_inventory;
CREATE DATABASE network_inventory CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE network_inventory;

-- Lokasi fisik perangkat
CREATE TABLE locations (
    location_id INT AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(80) NOT NULL UNIQUE,
    building    VARCHAR(80) NOT NULL,
    floor_no    TINYINT NOT NULL DEFAULT 1
) ENGINE=InnoDB;

-- Jenis perangkat (router, switch, dll.)
CREATE TABLE device_types (
    type_id   INT AUTO_INCREMENT PRIMARY KEY,
    type_name VARCHAR(40) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- Perangkat jaringan
CREATE TABLE devices (
    device_id     INT AUTO_INCREMENT PRIMARY KEY,
    hostname      VARCHAR(60) NOT NULL UNIQUE,
    type_id       INT NOT NULL,
    location_id   INT NOT NULL,
    vendor        VARCHAR(40) NOT NULL,
    model         VARCHAR(60) NOT NULL,
    serial_number VARCHAR(40) NOT NULL UNIQUE,
    status        ENUM('active','maintenance','retired') NOT NULL DEFAULT 'active',
    purchase_date DATE,
    created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_devices_type     FOREIGN KEY (type_id)     REFERENCES device_types(type_id),
    CONSTRAINT fk_devices_location FOREIGN KEY (location_id) REFERENCES locations(location_id)
) ENGINE=InnoDB;

-- VLAN (nomor VLAN valid 1-4094)
CREATE TABLE vlans (
    vlan_id     SMALLINT PRIMARY KEY,
    name        VARCHAR(40) NOT NULL UNIQUE,
    description VARCHAR(120),
    CONSTRAINT chk_vlan_range CHECK (vlan_id BETWEEN 1 AND 4094)
) ENGINE=InnoDB;

-- Subnet IP; setiap subnet bisa dikaitkan dengan satu VLAN
CREATE TABLE subnets (
    subnet_id       INT AUTO_INCREMENT PRIMARY KEY,
    network_address VARCHAR(15) NOT NULL,
    cidr            TINYINT NOT NULL,
    gateway_ip      VARCHAR(15),
    vlan_id         SMALLINT,
    description     VARCHAR(120),
    UNIQUE KEY uq_subnet (network_address, cidr),
    CONSTRAINT chk_cidr CHECK (cidr BETWEEN 8 AND 30),
    CONSTRAINT fk_subnets_vlan FOREIGN KEY (vlan_id) REFERENCES vlans(vlan_id)
) ENGINE=InnoDB;

-- Interface/port perangkat (mode access/trunk/routed)
CREATE TABLE interfaces (
    interface_id INT AUTO_INCREMENT PRIMARY KEY,
    device_id    INT NOT NULL,
    name         VARCHAR(30) NOT NULL,
    mode         ENUM('access','trunk','routed') NOT NULL DEFAULT 'access',
    access_vlan  SMALLINT,
    status       ENUM('up','down','admin_down') NOT NULL DEFAULT 'down',
    description  VARCHAR(120),
    UNIQUE KEY uq_device_interface (device_id, name),
    CONSTRAINT fk_if_device FOREIGN KEY (device_id)   REFERENCES devices(device_id) ON DELETE CASCADE,
    CONSTRAINT fk_if_vlan   FOREIGN KEY (access_vlan) REFERENCES vlans(vlan_id)
) ENGINE=InnoDB;

-- Alokasi alamat IP (satu IP hanya boleh dipakai satu kali)
CREATE TABLE ip_assignments (
    assignment_id INT AUTO_INCREMENT PRIMARY KEY,
    ip_address    VARCHAR(15) NOT NULL UNIQUE,
    subnet_id     INT NOT NULL,
    interface_id  INT,
    assigned_to   VARCHAR(80) NOT NULL,
    assigned_at   DATE NOT NULL,
    CONSTRAINT fk_ip_subnet FOREIGN KEY (subnet_id)    REFERENCES subnets(subnet_id),
    CONSTRAINT fk_ip_if     FOREIGN KEY (interface_id) REFERENCES interfaces(interface_id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- Riwayat backup konfigurasi
CREATE TABLE config_backups (
    backup_id   INT AUTO_INCREMENT PRIMARY KEY,
    device_id   INT NOT NULL,
    backup_date DATE NOT NULL,
    filename    VARCHAR(120) NOT NULL,
    notes       VARCHAR(200),
    CONSTRAINT fk_backup_device FOREIGN KEY (device_id) REFERENCES devices(device_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Log perawatan/perubahan perangkat
CREATE TABLE maintenance_logs (
    log_id      INT AUTO_INCREMENT PRIMARY KEY,
    device_id   INT NOT NULL,
    log_date    DATE NOT NULL,
    technician  VARCHAR(60) NOT NULL,
    description VARCHAR(255) NOT NULL,
    CONSTRAINT fk_log_device FOREIGN KEY (device_id) REFERENCES devices(device_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Index untuk mempercepat query yang sering dipakai
CREATE INDEX idx_interfaces_vlan   ON interfaces(access_vlan);
CREATE INDEX idx_backups_device_dt ON config_backups(device_id, backup_date);
CREATE INDEX idx_logs_device_dt    ON maintenance_logs(device_id, log_date);
CREATE INDEX idx_ip_subnet         ON ip_assignments(subnet_id);
