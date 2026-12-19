# Relasi data Piposmart

```mermaid
erDiagram
  users ||--o{ items : memiliki
  users ||--o{ employees : memiliki
  users ||--o{ expenses : memiliki
  users {
    int id PK
    varchar email UK
    varchar password_hash
    varchar name
    varchar outlet
    varchar role
    int session_version
  }
  items {
    int id PK
    int owner_id FK
    varchar customer
    varchar service
    int quantity
    int price
    enum status
    boolean paid
    bigint created
    bigint due
  }
  employees {
    int id PK
    int owner_id FK
    varchar name
    varchar position
    varchar phone
    bigint created
  }
  expenses {
    int id PK
    int owner_id FK
    varchar description
    int amount
    bigint created
  }
```

Satu akun mengelola satu outlet dan memiliki banyak transaksi. Setiap transaksi mencatat satu layanan dengan jumlah unit dan harga satuan dalam rupiah. API menggunakan ID dari JWT untuk membatasi akses. Kolom `session_version` bertambah saat logout sehingga token lama tidak berlaku lagi.

`created` dan `due` menggunakan detik Unix. Aplikasi menampilkan waktu lokal perangkat. Transaksi yang belum selesai dan telah melewati estimasi masuk kategori Terlambat. Transaksi aktif lainnya masuk Harus Selesai. Jumlah pelanggan dihitung berdasarkan nama berbeda di outlet.

Skema SQL tersedia di [migrasi pertama](../backend/db/migrations/001_init.sql) dan [migrasi operasional](../backend/db/migrations/002_operational.sql). Jalankan keduanya lalu [seed](../backend/db/seed.sql) satu kali pada database baru. Untuk database yang sudah ada, jalankan migrasi operasional satu kali sebelum memperbarui API.
