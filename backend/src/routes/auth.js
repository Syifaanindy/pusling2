// Route akun pengguna: Register (Create), Login (Read + validasi role),
// lihat profil (Read), ubah profil (Update), dan hapus akun (Delete).
// Sama seperti backend/src/routes/auth.js di EMBIM, ditambah kolom role
// (petugas | dokter | apoteker | puskesmas) menggantikan cek role di klien.
const router = require('express').Router();
const bcrypt = require('bcryptjs');
const db = require('../db');
const { asyncHandler, HttpError, wajib } = require('../helpers');

const ROLE_VALID = ['petugas', 'dokter', 'apoteker', 'puskesmas'];
const KOLOM_PUBLIK = 'id_pengguna, nama, email, no_telepon, role, dibuat_pada';

// CREATE - POST /api/auth/register
router.post('/register', asyncHandler(async (req, res) => {
  wajib(req.body, ['nama', 'email', 'kata_sandi', 'role']);
  const { nama, email, no_telepon, kata_sandi, role } = req.body;

  if (!ROLE_VALID.includes(role)) {
    throw new HttpError(400, `Role tidak valid: ${role}`);
  }
  if (String(kata_sandi).length < 6) {
    throw new HttpError(400, 'Kata sandi minimal 6 karakter.');
  }
  const [ada] = await db.query('SELECT id_pengguna FROM pengguna WHERE email = ?', [email]);
  if (ada.length) throw new HttpError(409, 'Email sudah terdaftar.');

  const hash = await bcrypt.hash(String(kata_sandi), 10);
  const [hasil] = await db.query(
    'INSERT INTO pengguna (nama, email, no_telepon, kata_sandi, role) VALUES (?, ?, ?, ?, ?)',
    [nama.trim(), email.trim().toLowerCase(), no_telepon || null, hash, role],
  );
  const [rows] = await db.query(
    `SELECT ${KOLOM_PUBLIK} FROM pengguna WHERE id_pengguna = ?`, [hasil.insertId],
  );
  res.status(201).json(rows[0]);
}));

// READ - POST /api/auth/login
// Body: { email, kata_sandi, role } — role wajib sama dengan role akun
// (perilaku lama login.dart yang dulu memeriksa role di Firestore Users).
router.post('/login', asyncHandler(async (req, res) => {
  wajib(req.body, ['email', 'kata_sandi', 'role']);
  const [rows] = await db.query('SELECT * FROM pengguna WHERE email = ?', [
    String(req.body.email).trim().toLowerCase(),
  ]);
  const akun = rows[0];
  const cocok = akun && (await bcrypt.compare(String(req.body.kata_sandi), akun.kata_sandi));
  if (!cocok) throw new HttpError(401, 'Email atau kata sandi salah.');
  if (akun.role !== String(req.body.role).trim().toLowerCase()) {
    throw new HttpError(401,
      `Role akun "${akun.role}" tidak sesuai dengan pilihan "${String(req.body.role).trim().toLowerCase()}".`);
  }

  delete akun.kata_sandi;
  res.json(akun);
}));

// READ - GET /api/auth/pengguna/:id
router.get('/pengguna/:id', asyncHandler(async (req, res) => {
  const [rows] = await db.query(
    `SELECT ${KOLOM_PUBLIK} FROM pengguna WHERE id_pengguna = ?`, [req.params.id],
  );
  if (!rows.length) throw new HttpError(404, 'Pengguna tidak ditemukan.');
  res.json(rows[0]);
}));

// UPDATE - PUT /api/auth/pengguna/:id
router.put('/pengguna/:id', asyncHandler(async (req, res) => {
  wajib(req.body, ['nama']);
  await db.query('UPDATE pengguna SET nama = ?, no_telepon = ? WHERE id_pengguna = ?', [
    req.body.nama, req.body.no_telepon ?? null, req.params.id,
  ]);
  const [rows] = await db.query(
    `SELECT ${KOLOM_PUBLIK} FROM pengguna WHERE id_pengguna = ?`, [req.params.id],
  );
  if (!rows.length) throw new HttpError(404, 'Pengguna tidak ditemukan.');
  res.json(rows[0]);
}));

// DELETE - DELETE /api/auth/pengguna/:id
router.delete('/pengguna/:id', asyncHandler(async (req, res) => {
  const [hasil] = await db.query('DELETE FROM pengguna WHERE id_pengguna = ?', [req.params.id]);
  if (!hasil.affectedRows) throw new HttpError(404, 'Pengguna tidak ditemukan.');
  res.json({ pesan: 'Akun berhasil dihapus.', id_pengguna: Number(req.params.id) });
}));

module.exports = router;
