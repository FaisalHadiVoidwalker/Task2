from pathlib import Path

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_ALIGN_VERTICAL, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Inches, Pt, RGBColor


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "Dokumen Teknis Tugas 2 PABP - Faisal Hadi Saik.docx"


BLUE = RGBColor(31, 78, 121)
LIGHT_BLUE = "D9EAF7"
LIGHT_GRAY = "F3F6FA"
DARK = RGBColor(15, 23, 42)
MUTED = RGBColor(71, 85, 105)


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), fill)


def set_cell_text(cell, text, bold=False, color=None, size=10):
    cell.text = ""
    paragraph = cell.paragraphs[0]
    paragraph.alignment = WD_ALIGN_PARAGRAPH.LEFT
    run = paragraph.add_run(text)
    run.bold = bold
    run.font.name = "Calibri"
    run.font.size = Pt(size)
    if color is not None:
        run.font.color.rgb = color
    cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER


def set_cell_width(cell, width):
    cell.width = width
    tc_pr = cell._tc.get_or_add_tcPr()
    tc_w = tc_pr.find(qn("w:tcW"))
    if tc_w is None:
        tc_w = OxmlElement("w:tcW")
        tc_pr.append(tc_w)
    tc_w.set(qn("w:w"), str(int(width.twips)))
    tc_w.set(qn("w:type"), "dxa")


def set_table_layout(table, widths):
    table.autofit = False
    table.allow_autofit = False
    total = sum(width.twips for width in widths)
    tbl_pr = table._tbl.tblPr
    tbl_w = tbl_pr.find(qn("w:tblW"))
    if tbl_w is None:
        tbl_w = OxmlElement("w:tblW")
        tbl_pr.append(tbl_w)
    tbl_w.set(qn("w:w"), str(int(total)))
    tbl_w.set(qn("w:type"), "dxa")

    tbl_grid = table._tbl.tblGrid
    if tbl_grid is None:
        tbl_grid = OxmlElement("w:tblGrid")
        table._tbl.insert(1, tbl_grid)
    for child in list(tbl_grid):
        tbl_grid.remove(child)
    for width in widths:
        grid_col = OxmlElement("w:gridCol")
        grid_col.set(qn("w:w"), str(int(width.twips)))
        tbl_grid.append(grid_col)


def add_page_number(section):
    footer = section.footer
    paragraph = footer.paragraphs[0]
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = paragraph.add_run()
    fld_char1 = OxmlElement("w:fldChar")
    fld_char1.set(qn("w:fldCharType"), "begin")
    instr_text = OxmlElement("w:instrText")
    instr_text.set(qn("xml:space"), "preserve")
    instr_text.text = "PAGE"
    fld_char2 = OxmlElement("w:fldChar")
    fld_char2.set(qn("w:fldCharType"), "end")
    run._r.append(fld_char1)
    run._r.append(instr_text)
    run._r.append(fld_char2)


def add_heading(doc, text, level=1):
    paragraph = doc.add_heading(text, level=level)
    paragraph.alignment = WD_ALIGN_PARAGRAPH.LEFT
    for run in paragraph.runs:
        run.font.name = "Calibri"
        run.font.color.rgb = BLUE if level <= 2 else DARK
        run.font.bold = True
    return paragraph


def add_body(doc, text):
    paragraph = doc.add_paragraph()
    paragraph.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    paragraph.paragraph_format.first_line_indent = Cm(0.75)
    paragraph.paragraph_format.line_spacing = 1.15
    paragraph.paragraph_format.space_after = Pt(6)
    run = paragraph.add_run(text)
    run.font.name = "Calibri"
    run.font.size = Pt(11)
    run.font.color.rgb = DARK
    return paragraph


def add_list(doc, items, numbered=False):
    style = "List Number" if numbered else "List Bullet"
    for item in items:
        paragraph = doc.add_paragraph(style=style)
        paragraph.paragraph_format.space_after = Pt(3)
        run = paragraph.add_run(item)
        run.font.name = "Calibri"
        run.font.size = Pt(10.5)


def add_caption(doc, text):
    paragraph = doc.add_paragraph()
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    paragraph.paragraph_format.space_before = Pt(3)
    paragraph.paragraph_format.space_after = Pt(9)
    run = paragraph.add_run(text)
    run.italic = True
    run.font.name = "Calibri"
    run.font.size = Pt(9)
    run.font.color.rgb = MUTED


def add_table(doc, headers, rows, widths=None, caption=None):
    heading = doc.add_paragraph()
    heading.paragraph_format.space_before = Pt(4)
    heading.paragraph_format.space_after = Pt(2)
    run = heading.add_run(" | ".join(headers))
    run.bold = True
    run.font.name = "Calibri"
    run.font.size = Pt(10)
    run.font.color.rgb = BLUE

    for row in rows:
        paragraph = doc.add_paragraph()
        paragraph.paragraph_format.left_indent = Cm(0.35)
        paragraph.paragraph_format.space_after = Pt(3)
        for index, value in enumerate(row):
            if index > 0:
                separator = paragraph.add_run(" | ")
                separator.font.color.rgb = MUTED
            label = paragraph.add_run(f"{headers[index]}: ")
            label.bold = True
            label.font.name = "Calibri"
            label.font.size = Pt(9.5)
            text = paragraph.add_run(value)
            text.font.name = "Calibri"
            text.font.size = Pt(9.5)
    if caption:
        add_caption(doc, caption)
    return None


def add_code_block(doc, text, caption=None):
    for line in text.splitlines():
        paragraph = doc.add_paragraph()
        paragraph.paragraph_format.left_indent = Cm(0.6)
        paragraph.paragraph_format.right_indent = Cm(0.4)
        paragraph.paragraph_format.space_after = Pt(0)
        p_pr = paragraph._p.get_or_add_pPr()
        shd = OxmlElement("w:shd")
        shd.set(qn("w:fill"), LIGHT_GRAY)
        p_pr.append(shd)
        run = paragraph.add_run(line if line else " ")
        run.font.name = "Consolas"
        run.font.size = Pt(9)
        run.font.color.rgb = DARK
    if caption:
        add_caption(doc, caption)


def add_architecture_diagram(doc):
    lines = [
        "Flutter Mobile App -> HTTP/JSON Request + Bearer Token -> Express REST API",
        "Provider State -> JWT Middleware Validation -> Backend Business Logic",
        "Secure Storage -> Authorized API Access -> SQLite Database",
    ]
    for line in lines:
        paragraph = doc.add_paragraph()
        paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
        paragraph.paragraph_format.space_after = Pt(4)
        run = paragraph.add_run(line)
        run.bold = True
        run.font.name = "Calibri"
        run.font.size = Pt(10)
        run.font.color.rgb = BLUE
    add_caption(doc, "Gambar 2.1 Arsitektur client-server aplikasi mobile")


def add_cover(doc):
    section = doc.sections[0]
    section.top_margin = Cm(2.5)
    section.bottom_margin = Cm(2.5)
    section.left_margin = Cm(3)
    section.right_margin = Cm(3)

    for text, size, bold in [
        ("LAPORAN TUGAS 2", 16, True),
        ("PENGEMBANGAN APLIKASI BERBASIS PLATFORM", 15, True),
        ("NETWORK INFILTRATION MONITORING MOBILE", 15, True),
    ]:
        paragraph = doc.add_paragraph()
        paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run = paragraph.add_run(text)
        run.font.name = "Calibri"
        run.font.size = Pt(size)
        run.bold = bold
        run.font.color.rgb = BLUE

    doc.add_paragraph()
    meta = [
        ("Mata Kuliah", "Pengembangan Aplikasi Berbasis Platform"),
        ("Dosen", "Muhammad Sidik Asyaky, S.T., M.T."),
        ("Semester", "4 Tahun Akademik 2025/2026"),
    ]
    for label, value in meta:
        paragraph = doc.add_paragraph()
        paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run = paragraph.add_run(f"{label} : {value}")
        run.font.name = "Calibri"
        run.font.size = Pt(11)

    doc.add_paragraph()
    paragraph = doc.add_paragraph()
    paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = paragraph.add_run("Oleh :")
    run.font.name = "Calibri"
    run.font.size = Pt(11)
    run.bold = True

    for text in ["Nama : Faisal Hadi Saik", "NPM : 247006111052"]:
        paragraph = doc.add_paragraph()
        paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run = paragraph.add_run(text)
        run.font.name = "Calibri"
        run.font.size = Pt(11)

    for _ in range(9):
        doc.add_paragraph()

    for text in [
        "PROGRAM STUDI INFORMATIKA",
        "FAKULTAS TEKNIK",
        "UNIVERSITAS SILIWANGI",
        "TASIKMALAYA",
        "2026",
    ]:
        paragraph = doc.add_paragraph()
        paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run = paragraph.add_run(text)
        run.font.name = "Calibri"
        run.font.size = Pt(11)
        run.bold = True

    doc.add_page_break()


def build_doc():
    doc = Document()
    styles = doc.styles
    styles["Normal"].font.name = "Calibri"
    styles["Normal"].font.size = Pt(11)

    add_cover(doc)

    section = doc.sections[0]
    section.top_margin = Cm(2.5)
    section.bottom_margin = Cm(2)
    section.left_margin = Cm(3)
    section.right_margin = Cm(2.5)
    add_page_number(section)

    add_heading(doc, "BAB I", 1).alignment = WD_ALIGN_PARAGRAPH.CENTER
    add_heading(doc, "PENDAHULUAN", 1).alignment = WD_ALIGN_PARAGRAPH.CENTER
    add_heading(doc, "A. Latar Belakang", 2)
    add_body(
        doc,
        "Perkembangan aplikasi mobile mendorong kebutuhan sistem yang dapat diakses secara fleksibel melalui perangkat Android. "
        "Pada arsitektur modern, aplikasi mobile tidak berdiri sendiri, tetapi berkomunikasi dengan backend melalui REST API. "
        "Backend menangani logika bisnis, autentikasi, validasi, dan penyimpanan data, sedangkan aplikasi mobile berperan sebagai antarmuka pengguna yang ringan dan responsif.",
    )
    add_body(
        doc,
        "Dalam tugas ini dikembangkan aplikasi Network Infiltration Monitoring Mobile menggunakan Flutter. Aplikasi ini merupakan kelanjutan dari sistem Network Infiltration Monitor yang sebelumnya berbasis web, kemudian disesuaikan menjadi client mobile yang terhubung ke REST API sendiri. "
        "Integrasi dilakukan melalui HTTP request dengan format JSON dan mekanisme autentikasi JSON Web Token (JWT). Token disimpan pada perangkat menggunakan secure storage, lalu dikirim pada setiap request yang membutuhkan otorisasi.",
    )
    add_body(
        doc,
        "Pengembangan aplikasi ini juga menerapkan layered architecture pada sisi Flutter, yaitu pemisahan antara models, services, providers, screens, dan widgets. Pendekatan tersebut membantu membuat kode lebih terstruktur, mudah diuji, dan mudah dikembangkan. Selain itu, Provider digunakan sebagai state management utama untuk menampilkan three-state UI berupa loading, error, dan data berhasil ditampilkan.",
    )

    add_heading(doc, "B. Deskripsi Aplikasi", 2)
    add_table(
        doc,
        ["Komponen", "Keterangan"],
        [
            ("Nama Aplikasi", "Network Infiltration Monitoring Mobile"),
            ("Jenis Aplikasi", "Aplikasi mobile Flutter berbasis REST API untuk Android"),
            ("Tujuan", "Memantau dan mengelola status node jaringan melalui perangkat mobile"),
            ("Backend", "Node.js, Express.js, SQLite, JWT, password hashing dengan crypto"),
            ("Frontend Mobile", "Flutter, Provider, HTTP client, flutter_secure_storage, Material Design"),
        ],
        widths=[Inches(1.8), Inches(4.7)],
        caption="Tabel 1.1 Deskripsi umum aplikasi",
    )
    add_body(
        doc,
        "Aplikasi menyediakan fitur registrasi, login, validasi sesi, dashboard monitoring node, ringkasan status, filter status, tambah node, ubah status node, dan riwayat perubahan status. "
        "Sisi mobile berkomunikasi dengan backend melalui endpoint yang dilindungi JWT. Apabila token tidak tersedia atau tidak valid, backend menolak request dengan status 401 sehingga data node hanya dapat diakses oleh pengguna yang telah terautentikasi.",
    )
    add_list(
        doc,
        [
            "Authentication: registrasi, login, validasi sesi, logout, penyimpanan token.",
            "Monitoring node: melihat daftar node, ringkasan status, filter, refresh, dan polling otomatis.",
            "Manajemen node: menambah node, mengubah status node, dan melihat riwayat status.",
            "State management: Provider dengan state loading, error, dan loaded.",
            "Dokumentasi dan testing: README teknis, flutter analyze, flutter test, build APK, dan audit dependency backend.",
        ],
    )

    doc.add_page_break()
    add_heading(doc, "BAB II", 1).alignment = WD_ALIGN_PARAGRAPH.CENTER
    add_heading(doc, "ARSITEKTUR DAN IMPLEMENTASI", 1).alignment = WD_ALIGN_PARAGRAPH.CENTER

    add_heading(doc, "A. Arsitektur Sistem", 2)
    add_body(
        doc,
        "Sistem menggunakan arsitektur client-server. Aplikasi Flutter menjadi client mobile yang mengirim request melalui protokol HTTP. Backend Express menerima request, melakukan validasi token JWT, memproses logika aplikasi, lalu berinteraksi dengan database SQLite. Response dikembalikan dalam format JSON agar mudah diparsing oleh aplikasi mobile.",
    )
    add_architecture_diagram(doc)
    add_list(
        doc,
        [
            "Pengguna membuka aplikasi Flutter pada perangkat Android.",
            "AuthGate memeriksa token yang tersimpan di secure storage.",
            "Jika belum login, pengguna diarahkan ke halaman login atau registrasi.",
            "Setelah login berhasil, backend mengirim JWT dan data pengguna.",
            "Aplikasi menyimpan token dan mengirimnya sebagai Authorization: Bearer token.",
            "Backend memvalidasi token sebelum mengizinkan akses ke endpoint node.",
            "Data node ditampilkan pada dashboard dengan state loading, error, atau loaded.",
        ],
        numbered=True,
    )

    add_heading(doc, "B. Implementasi Backend", 2)
    add_body(
        doc,
        "Backend berada pada folder backend dan dikembangkan menggunakan Express.js serta SQLite. File utama backend adalah server.js yang berisi konfigurasi server, koneksi database, fungsi helper SQLite, hashing password, pembuatan dan verifikasi JWT, middleware autentikasi, serta route API.",
    )
    add_table(
        doc,
        ["Bagian Backend", "Fungsi"],
        [
            ("server.js", "Entry point REST API, inisialisasi database, route, dan middleware."),
            ("users table", "Menyimpan akun pengguna dengan email unik dan password_hash."),
            ("nodes table", "Menyimpan data node berupa nama, IP address, status, dan created_at."),
            ("node_history table", "Menyimpan riwayat perubahan status node."),
            ("authenticate middleware", "Memvalidasi Authorization Bearer token sebelum endpoint node diproses."),
            ("JWT_SECRET dan DB_PATH", "Konfigurasi environment untuk secret token dan lokasi database."),
        ],
        widths=[Inches(2.0), Inches(4.5)],
        caption="Tabel 2.1 Struktur dan fungsi backend",
    )
    add_body(
        doc,
        "Password pengguna tidak disimpan dalam bentuk plain text. Backend menggunakan fungsi hashing berbasis crypto.pbkdf2Sync dengan salt. Token JWT dibuat menggunakan algoritma HS256 dan berisi sub, email, iat, serta exp. Dengan demikian backend dapat melakukan autentikasi stateless pada setiap request yang membutuhkan proteksi.",
    )

    add_heading(doc, "C. Daftar Endpoint API", 2)
    add_body(
        doc,
        "Endpoint API dibagi menjadi endpoint autentikasi dan endpoint node. Endpoint autentikasi digunakan untuk registrasi, login, dan validasi sesi. Endpoint node wajib menggunakan Bearer token sehingga hanya pengguna terautentikasi yang dapat membaca atau mengubah data node.",
    )
    add_table(
        doc,
        ["Method", "Endpoint", "Deskripsi", "Auth"],
        [
            ("POST", "/api/auth/register", "Registrasi pengguna baru", "Tidak"),
            ("POST", "/api/auth/login", "Login pengguna dan menghasilkan JWT", "Tidak"),
            ("GET", "/api/auth/me", "Mengambil data pengguna aktif", "Ya"),
            ("GET", "/api/health", "Health check backend", "Tidak"),
        ],
        widths=[Inches(0.8), Inches(1.8), Inches(3.2), Inches(0.7)],
        caption="Tabel 2.2 Endpoint autentikasi",
    )
    add_table(
        doc,
        ["Method", "Endpoint", "Deskripsi", "Auth"],
        [
            ("GET", "/api/nodes", "Mengambil seluruh data node", "Ya"),
            ("POST", "/api/nodes", "Menambahkan node baru", "Ya"),
            ("PUT", "/api/nodes/:id", "Memperbarui status node", "Ya"),
            ("GET", "/api/nodes/:id/history", "Mengambil riwayat status node", "Ya"),
        ],
        widths=[Inches(0.8), Inches(2.0), Inches(3.0), Inches(0.7)],
        caption="Tabel 2.3 Endpoint node",
    )
    add_code_block(
        doc,
        'Authorization: Bearer <token>\n\n'
        '{\n'
        '  "message": "Node berhasil ditambahkan",\n'
        '  "id": 1,\n'
        '  "name": "Gateway",\n'
        '  "ipAddress": "192.168.1.20",\n'
        '  "status": "normal"\n'
        '}',
        caption="Kode 2.1 Contoh header autentikasi dan response node",
    )

    add_heading(doc, "D. Implementasi Frontend Mobile", 2)
    add_body(
        doc,
        "Frontend mobile dikembangkan menggunakan Flutter. Struktur kode memisahkan model data, service HTTP, provider state, screen, dan widget reusable. Pemisahan ini sesuai dengan layered architecture yang diminta pada ketentuan tugas.",
    )
    add_table(
        doc,
        ["Folder/File", "Fungsi"],
        [
            ("lib/models", "Model data user, auth response, node, dan node history."),
            ("lib/services", "API service, auth service, dan node service untuk HTTP request."),
            ("lib/providers", "AuthProvider dan NodeProvider sebagai state management reaktif."),
            ("lib/screens", "Login, register, dashboard, detail node, dan auth gate."),
            ("lib/widgets", "Komponen UI reusable seperti status badge, node card, dan add node form."),
            ("lib/utils", "SecureStorage untuk penyimpanan JWT pada perangkat."),
        ],
        widths=[Inches(1.8), Inches(4.7)],
        caption="Tabel 2.4 Struktur direktori Flutter",
    )
    add_body(
        doc,
        "Komunikasi frontend dengan backend dilakukan melalui package http. Base URL API dikonfigurasi menggunakan API_BASE_URL melalui dart-define agar aplikasi dapat dijalankan pada Android emulator maupun perangkat fisik. Token JWT disimpan menggunakan flutter_secure_storage dan ditambahkan ke header request ketika aplikasi mengakses endpoint yang membutuhkan otorisasi.",
    )
    add_code_block(
        doc,
        "flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api",
        caption="Kode 2.2 Perintah menjalankan Flutter pada Android emulator",
    )

    add_heading(doc, "E. State Management dan Three-State UI", 2)
    add_body(
        doc,
        "Aplikasi menggunakan Provider sebagai state management utama. AuthProvider mengelola status autentikasi seperti initial, loading, authenticated, unauthenticated, dan error. NodeProvider mengelola data node dengan state initial, loading, loaded, dan error. Dengan pendekatan ini, UI dapat bereaksi terhadap perubahan data tanpa perlu mengelola state secara manual pada setiap screen.",
    )
    add_table(
        doc,
        ["State", "Tampilan yang Diberikan"],
        [
            ("Loading", "CircularProgressIndicator dan pesan memuat data."),
            ("Error", "Pesan gagal memuat data dan tombol coba lagi."),
            ("Loaded", "Dashboard node, ringkasan status, filter, list node, dan detail riwayat."),
            ("Empty", "Pesan belum ada node ketika data berhasil dimuat tetapi kosong."),
        ],
        widths=[Inches(1.4), Inches(5.1)],
        caption="Tabel 2.5 Implementasi three-state UI",
    )

    add_heading(doc, "F. Best Practice yang Digunakan", 2)
    add_list(
        doc,
        [
            "Layered architecture: kode dipisahkan berdasarkan models, services, providers, screens, dan widgets.",
            "JWT authentication: endpoint node dilindungi middleware dan Flutter mengirim Bearer token.",
            "Secure token storage: token disimpan menggunakan flutter_secure_storage.",
            "Input validation: email, password, status, dan IP address divalidasi pada frontend dan backend.",
            "Reactive state: Provider digunakan agar UI otomatis mengikuti perubahan state.",
            "User experience: tersedia loading state, retry, snackbar feedback, pull-to-refresh, filter status, dan polling otomatis.",
            "Accessibility: status badge, node card, dan ringkasan status diberi semantics label.",
            "Testing: project diverifikasi dengan flutter analyze, flutter test, build APK, npm audit, dan smoke test backend.",
        ],
    )

    add_heading(doc, "G. Pengujian", 2)
    add_body(
        doc,
        "Pengujian dilakukan untuk memastikan aplikasi dapat dibangun, dianalisis, dan berjalan sesuai ketentuan. Pengujian backend juga dilakukan untuk memastikan JWT benar-benar melindungi endpoint node.",
    )
    add_table(
        doc,
        ["Pengujian", "Hasil", "Keterangan"],
        [
            ("flutter analyze", "Lulus", "Tidak ditemukan issue analisis statis."),
            ("flutter test", "Lulus", "Widget test halaman login berhasil."),
            ("flutter build apk --debug", "Lulus", "APK debug berhasil dibuat."),
            ("npm audit --omit=dev", "Lulus", "Tidak ditemukan vulnerability."),
            ("Smoke test API", "Lulus", "Register, token, /auth/me, create node, read node, update status, dan history berhasil."),
            ("Proteksi endpoint", "Lulus", "GET /api/nodes tanpa token ditolak dengan status 401."),
        ],
        widths=[Inches(1.8), Inches(1.0), Inches(3.7)],
        caption="Tabel 2.6 Hasil pengujian aplikasi",
    )

    add_heading(doc, "H. Kesesuaian dengan Ketentuan Tugas 2", 2)
    add_table(
        doc,
        ["Ketentuan", "Status", "Implementasi"],
        [
            ("Flutter Android", "Sesuai", "Aplikasi dibangun dengan Flutter dan berhasil build APK debug."),
            ("REST API backend sendiri", "Sesuai", "Backend Express + SQLite berada pada folder backend."),
            ("JWT", "Sesuai", "Login menghasilkan token, token disimpan, dan endpoint node dilindungi middleware."),
            ("Provider", "Sesuai", "AuthProvider dan NodeProvider digunakan sebagai state management utama."),
            ("Three-state UI", "Sesuai", "Loading, error, loaded, dan empty state diimplementasikan."),
            ("Navigasi", "Sesuai", "AuthGate, login, register, dashboard, dan detail node."),
            ("Dokumentasi", "Sesuai", "README dan dokumen teknis menjelaskan setup, endpoint, dan demo."),
            ("Fitur tambahan", "Sesuai", "Tambah node, update status, riwayat, filter, refresh, polling, dan UI enhancement."),
        ],
        widths=[Inches(1.7), Inches(1.1), Inches(3.7)],
        caption="Tabel 2.7 Mapping ketentuan tugas dengan implementasi",
    )

    add_heading(doc, "I. Kesimpulan", 2)
    add_body(
        doc,
        "Berdasarkan hasil implementasi, aplikasi Network Infiltration Monitoring Mobile telah memenuhi ketentuan utama Tugas 2. Aplikasi menggunakan Flutter sebagai client mobile, terhubung dengan REST API backend, menerapkan autentikasi JWT, menyimpan token secara aman, menggunakan Provider sebagai state management, dan menampilkan three-state UI. Backend yang dikembangkan menyediakan endpoint autentikasi dan endpoint node yang dilindungi token.",
    )
    add_body(
        doc,
        "Fitur tambahan seperti tambah node, update status, riwayat status, filter status, refresh, polling otomatis, dan perbaikan aksesibilitas meningkatkan kualitas pengalaman pengguna. Dengan struktur kode yang modular dan dokumentasi yang tersedia, aplikasi dapat digunakan sebagai dasar pengembangan sistem monitoring jaringan yang lebih lengkap.",
    )

    doc.add_page_break()
    add_heading(doc, "LAMPIRAN", 1).alignment = WD_ALIGN_PARAGRAPH.CENTER
    add_body(doc, "Link Video Demonstrasi (URL): [isi setelah video demo diunggah]")
    add_body(doc, "Link Repository GitHub: [isi setelah repository dibuat dan dipush]")
    add_heading(doc, "Perintah Menjalankan Aplikasi", 2)
    add_code_block(
        doc,
        "cd backend\n"
        "npm install\n"
        "npm start\n\n"
        "flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api",
    )

    doc.save(OUT)
    return OUT


if __name__ == "__main__":
    output = build_doc()
    print(output)
