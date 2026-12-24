import ipaddress
import os
import pymysql
from dotenv import load_dotenv
from flask import Flask, flash, redirect, render_template, request, url_for

load_dotenv()          # membaca isi file .env
app = Flask(__name__)  # membuat aplikasi web
app.secret_key = os.getenv("SECRET_KEY", "ganti-ini-di-file-env")  # dibutuhkan untuk pesan flash


def get_connection():
    """Membuka koneksi ke database MySQL memakai data dari file .env"""
    return pymysql.connect(
        host=os.getenv("DB_HOST", "localhost"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_NAME", "network_inventory"),
        cursorclass=pymysql.cursors.DictCursor,
    )


def query(sql, params=None, one=False):
    """Menjalankan query SELECT. one=True -> kembalikan 1 baris saja."""
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            return cur.fetchone() if one else cur.fetchall()
    finally:
        conn.close()

def execute(sql, params=None):
    """Menjalankan INSERT/UPDATE/DELETE lalu menyimpannya (commit)."""
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
        conn.commit()
    finally:
        conn.close()

@app.route("/")
def dashboard():
    total = query(
        "SELECT COUNT(*) AS total, SUM(status = 'active') AS aktif FROM devices",
        one=True,
    )
    interface_bermasalah = query(
        "SELECT COUNT(*) AS jumlah FROM interfaces WHERE status <> 'up'",
        one=True,
    )
    perlu_backup = query(
        """SELECT COUNT(*) AS jumlah FROM v_device_overview
           WHERE status <> 'retired'
             AND (backup_terakhir IS NULL
                  OR backup_terakhir < DATE_SUB(CURDATE(), INTERVAL 30 DAY))""",
        one=True,
    )
    subnets = query("SELECT * FROM v_subnet_utilization ORDER BY persen_terpakai DESC")
    vlans = query(
        """SELECT v.vlan_id, v.name, COUNT(i.interface_id) AS jumlah_port
           FROM vlans v
           LEFT JOIN interfaces i ON i.access_vlan = v.vlan_id AND i.mode = 'access'
           GROUP BY v.vlan_id, v.name
           ORDER BY v.vlan_id"""
    )
    return render_template(
        "dashboard.html",
        total=total,
        interface_bermasalah=interface_bermasalah,
        perlu_backup=perlu_backup,
        subnets=subnets,
        vlans=vlans,
    )


@app.route("/devices")
def devices():
    # Mengambil isian dari alamat, misalnya /devices?q=SW&tipe=Switch
    q = request.args.get("q", "").strip()
    tipe = request.args.get("tipe", "")
    status = request.args.get("status", "")

    sql = "SELECT * FROM v_device_overview WHERE 1 = 1"
    params = []

    if q:
        sql += " AND (hostname LIKE %s OR model LIKE %s OR lokasi LIKE %s)"
        like = "%" + q + "%"
        params += [like, like, like]
    if tipe:
        sql += " AND type_name = %s"
        params.append(tipe)
    if status:
        sql += " AND status = %s"
        params.append(status)

    sql += " ORDER BY hostname"

    rows = query(sql, params)
    types = query("SELECT type_name FROM device_types ORDER BY type_name")
    return render_template(
        "devices.html", devices=rows, types=types, q=q, tipe=tipe, status=status
    )

@app.route("/ip", methods=["GET", "POST"])
def ip_assignments():
    if request.method == "POST":
        ip = request.form.get("ip_address", "").strip()
        subnet_id = request.form.get("subnet_id", "")
        assigned_to = request.form.get("assigned_to", "").strip()

        if not ip or not subnet_id or not assigned_to:
            flash("Semua kolom wajib diisi.", "error")
        else:
            try:
                ipaddress.IPv4Address(ip)  # cek format IP di Python
            except ValueError:
                flash("Format alamat IP tidak valid.", "error")
            else:
                try:
                    execute(
                        """INSERT INTO ip_assignments
                           (ip_address, subnet_id, assigned_to, assigned_at)
                           VALUES (%s, %s, %s, CURDATE())""",
                        (ip, subnet_id, assigned_to),
                    )
                    flash(f"Berhasil: {ip} dialokasikan untuk {assigned_to}.", "ok")
                except pymysql.MySQLError as e:
                    kode = e.args[0]
                    if kode == 1062:
                        flash(f"Gagal: IP {ip} sudah dipakai.", "error")
                    elif kode == 1644:  # pesan dari trigger kita
                        flash("Ditolak oleh database: " + str(e.args[1]), "error")
                    else:
                        flash("Terjadi kesalahan pada database.", "error")
        return redirect(url_for("ip_assignments"))

    # Fitur "Cari IP kosong": memanggil stored procedure sp_next_free_ip
    cari = request.args.get("cari", "")
    ip_saran = None
    if cari:
        hasil = query("CALL sp_next_free_ip(%s)", (cari,), one=True)
        if hasil:
            ip_saran = hasil["ip_kosong"]
            flash(f"IP kosong pertama pada subnet ini: {ip_saran}", "ok")
        else:
            flash("Subnet ini sudah penuh, tidak ada IP kosong.", "error")

    subnets = query(
        """SELECT s.subnet_id, CONCAT(s.network_address, '/', s.cidr) AS label, v.name AS vlan
           FROM subnets s LEFT JOIN vlans v ON v.vlan_id = s.vlan_id
           ORDER BY s.network_address"""
    )
    rows = query(
        """SELECT a.ip_address, CONCAT(s.network_address, '/', s.cidr) AS subnet,
                  v.name AS vlan, a.assigned_to, a.assigned_at
           FROM ip_assignments a
           JOIN subnets s ON s.subnet_id = a.subnet_id
           LEFT JOIN vlans v ON v.vlan_id = s.vlan_id
           ORDER BY INET_ATON(a.ip_address)"""
    )
    return render_template(
        "ip.html", subnets=subnets, rows=rows, ip_saran=ip_saran, cari=cari
    )
if __name__ == "__main__":
    app.run(debug=True)