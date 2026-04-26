# Task2 - Network Infiltration Monitoring

Aplikasi mobile Flutter untuk memantau status node jaringan dengan backend REST API Express + SQLite. Project ini dibuat untuk Tugas 2 Pengembangan Aplikasi Berbasis Platform: integrasi Flutter, REST API, JWT, Provider, navigasi, dan three-state UI.

## Fitur

- Registrasi, login, validasi sesi, dan logout berbasis JWT.
- Token disimpan dengan `flutter_secure_storage` dan dikirim sebagai `Authorization: Bearer <token>`.
- Dashboard monitoring node dengan ringkasan status, filter status, pull-to-refresh, polling otomatis, dan state loading/error/data.
- Tambah node, ubah status node, dan lihat riwayat status node.
- Struktur layered: `models`, `services`, `providers`, `screens`, `widgets`.
- Backend mandiri dengan endpoint auth, endpoint node, SQLite, hashing password, dan middleware JWT.

## Struktur Project

```text
lib/
  models/       Model data user, auth, node, dan history
  services/     HTTP client, auth service, node service
  providers/    Provider untuk state auth dan node
  screens/      Login, register, dashboard, detail node
  widgets/      Komponen UI reusable
backend/
  server.js     REST API Express + SQLite + JWT
  database.db   Database lokal SQLite
```

## Menjalankan Backend

```bash
cd backend
npm install
npm start
```

Default backend berjalan di:

```text
http://localhost:3000/api
```

Environment opsional:

```bash
PORT=3000
DB_PATH=database.db
JWT_SECRET=ubah-secret-ini
JWT_TTL_SECONDS=86400
```

## Menjalankan Flutter

Untuk Android emulator:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
```

Untuk device Android fisik, ganti IP dengan IP komputer yang menjalankan backend:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.x.x:3000/api
```

Pastikan komputer dan perangkat berada pada jaringan yang sama.

## Endpoint Backend

Auth:

- `POST /api/auth/register`
- `POST /api/auth/login`
- `GET /api/auth/me`

Node, wajib Bearer token:

- `GET /api/nodes`
- `POST /api/nodes`
- `PUT /api/nodes/:id`
- `GET /api/nodes/:id/history`

Health check:

- `GET /api/health`

## Skenario Demo 4-7 Menit

1. Jalankan backend dan tunjukkan `GET /api/health`.
2. Jalankan aplikasi Flutter dengan `API_BASE_URL`.
3. Registrasi akun baru lalu login.
4. Tunjukkan dashboard: loading, data node, ringkasan status, dan filter.
5. Tambahkan node baru dengan IP valid.
6. Ubah status node dan buka detail untuk melihat riwayat.
7. Logout, lalu login ulang untuk membuktikan alur JWT dan penyimpanan token.

## Testing

```bash
flutter analyze
flutter test
flutter build apk --debug
```

Backend smoke test dapat dilakukan dengan REST client atau `Invoke-RestMethod`/`curl`:

1. Register/login untuk mendapat token.
2. Akses `/api/auth/me` memakai header Bearer token.
3. Akses `/api/nodes` memakai header Bearer token.

## Catatan Keamanan

- `JWT_SECRET` default hanya untuk development. Untuk demo/pengumpulan, gunakan secret sendiri lewat environment.
- Backend memakai HTTP lokal untuk kemudahan pengujian Android. Untuk produksi, gunakan HTTPS dan matikan cleartext traffic.
