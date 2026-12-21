// Koneksi ke MySQL (XAMPP) memakai connection pool dari mysql2.
// Sama seperti backend/src/db.js di EMBIM: pool membuat beberapa koneksi
// sekaligus sehingga banyak request dari aplikasi Flutter bisa dilayani.
//
// Konfigurasi lewat file backend/.env (lihat backend/.env.example):
//   DB_HOST=127.0.0.1  DB_PORT=3306  DB_USER=root  DB_PASSWORD=  DB_NAME=pusling_db
require('dotenv').config();
const mysql = require('mysql2/promise');

// 127.0.0.1 dipakai (bukan "localhost") karena Node.js di Windows bisa
// mengartikan "localhost" sebagai IPv6 ::1, sedangkan MySQL di XAMPP
// biasanya hanya mendengarkan di IPv4 -> error ECONNREFUSED ::1:3306.
const host = process.env.DB_HOST || '127.0.0.1';
const lokal = ['127.0.0.1', 'localhost', '::1'].includes(host);

const pool = mysql.createPool({
  host,
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'pusling_db',
  waitForConnections: true,
  connectionLimit: 10,
  dateStrings: true, // kolom DATE/DATETIME dikirim sebagai teks "2026-05-13"
  allowPublicKeyRetrieval: lokal,
});

module.exports = pool;
