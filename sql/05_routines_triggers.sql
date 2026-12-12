-- =====================================================
-- Stored procedure & trigger
-- =====================================================
USE network_inventory;

DROP PROCEDURE IF EXISTS sp_devices_need_backup;
DROP PROCEDURE IF EXISTS sp_next_free_ip;
DROP TRIGGER   IF EXISTS trg_ip_validate;
DROP TRIGGER   IF EXISTS trg_device_status_log;

DELIMITER //

-- Perangkat yang belum di-backup selama p_hari hari (atau tidak pernah)
CREATE PROCEDURE sp_devices_need_backup(IN p_hari INT)
BEGIN
    SELECT d.hostname, d.status, MAX(b.backup_date) AS backup_terakhir
    FROM devices d
    LEFT JOIN config_backups b ON b.device_id = d.device_id
    WHERE d.status <> 'retired'
    GROUP BY d.device_id, d.hostname, d.status
    HAVING backup_terakhir IS NULL
        OR backup_terakhir < DATE_SUB(CURDATE(), INTERVAL p_hari DAY)
    ORDER BY backup_terakhir;
END //

-- Cari IP host pertama yang masih kosong pada suatu subnet
CREATE PROCEDURE sp_next_free_ip(IN p_subnet_id INT)
BEGIN
    WITH RECURSIVE host_ke (n) AS (
        SELECT 1 UNION ALL SELECT n + 1 FROM host_ke WHERE n < 254
    )
    SELECT INET_NTOA(INET_ATON(s.network_address) + h.n) AS ip_kosong
    FROM subnets s
    JOIN host_ke h
    LEFT JOIN ip_assignments a
           ON a.ip_address = INET_NTOA(INET_ATON(s.network_address) + h.n)
    WHERE s.subnet_id = p_subnet_id
      AND h.n <= POW(2, 32 - s.cidr) - 2
      AND a.assignment_id IS NULL
    ORDER BY h.n
    LIMIT 1;
END //

-- Trigger: tolak IP yang berada di luar subnet yang dipilih
CREATE TRIGGER trg_ip_validate
BEFORE INSERT ON ip_assignments
FOR EACH ROW
BEGIN
    DECLARE v_net VARCHAR(15);
    DECLARE v_cidr TINYINT;
    SELECT network_address, cidr INTO v_net, v_cidr
    FROM subnets WHERE subnet_id = NEW.subnet_id;
    IF (INET_ATON(NEW.ip_address) & ((0xFFFFFFFF << (32 - v_cidr)) & 0xFFFFFFFF))
       <> INET_ATON(v_net) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'IP address berada di luar subnet yang dipilih';
    END IF;
END //

-- Trigger: catat otomatis ke maintenance_logs setiap status perangkat berubah
CREATE TRIGGER trg_device_status_log
AFTER UPDATE ON devices
FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status THEN
        INSERT INTO maintenance_logs (device_id, log_date, technician, description)
        VALUES (NEW.device_id, CURDATE(), 'sistem',
                CONCAT('Status berubah dari ', OLD.status, ' menjadi ', NEW.status));
    END IF;
END //

DELIMITER ;

-- Contoh pemakaian:
-- CALL sp_devices_need_backup(30);
-- CALL sp_next_free_ip(1);
-- INSERT INTO ip_assignments (ip_address, subnet_id, assigned_to, assigned_at)
--   VALUES ('10.9.9.9', 1, 'Tes IP salah', CURDATE());   -- harus ditolak trigger
-- UPDATE devices SET status = 'maintenance' WHERE hostname = 'SW-ACC-01';
