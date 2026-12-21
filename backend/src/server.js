// Server REST API Pusling+.
// Aplikasi Flutter tidak bisa langsung membuka koneksi ke MySQL, jadi
// semua permintaan data lewat server ini (Flutter -> HTTP/JSON -> API -> MySQL).
// Pola sama persis dengan backend/src/server.js di EMBIM.
require('dotenv').config();
const express = require('express');
const cors = require('cors');
const db = require('./db');

const app = express();

app.use(cors()); // agar bisa diakses dari Flutter Web (Chrome)
app.use(express.json({ limit: '10mb' }));

// Mencatat setiap request di terminal (berguna saat demo).
app.use((req, res, next) => {
  const mulai = Date.now();
  res.on('finish', () => {
    console.log(`${req.method} ${req.originalUrl} -> ${res.statusCode} (${Date.now() - mulai} ms)`);
  });
  next();
});

app.get('/api', async (req, res) => {
  await db.query('SELECT 1');
  res.json({ pesan: 'API Pusling+ berjalan dan terhubung ke MySQL.' });
});

app.use('/api/auth', require('./routes/auth'));
app.use('/api/pasien', require('./routes/pasien'));
app.use('/api/pendaftaran', require('./routes/pendaftaran'));
app.use('/api/obat', require('./routes/obat'));
app.use('/api/jadwal', require('./routes/jadwal'));
app.use('/api/resep', require('./routes/resep'));
app.use('/api', require('./routes/master'));

app.use((req, res) => res.status(404).json({ pesan: 'Endpoint tidak ditemukan.' }));

// Semua error dikirim dalam format JSON { pesan: "..." }.
// eslint-disable-next-line no-unused-vars
app.use((err, req, res, next) => {
  const status = err.status || 500;
  if (status === 500) console.error(err);
  const pesan = status === 500
    ? (err.code === 'ECONNREFUSED'
        ? 'Server tidak bisa terhubung ke MySQL. Pastikan XAMPP (MySQL) sudah berjalan.'
        : 'Terjadi kesalahan pada server.')
    : err.message;
  res.status(status).json({ pesan });
});

const PORT = Number(process.env.PORT || 3000);
app.listen(PORT, '0.0.0.0', () => {
  console.log(`API Pusling+ berjalan di http://localhost:${PORT}/api`);
});
