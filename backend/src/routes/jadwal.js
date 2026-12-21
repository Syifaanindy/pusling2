// Jadwal Pusling (tabel jadwal_pusling): CRUD penuh.
const router = require('express').Router();
const db = require('../db');
const { asyncHandler, HttpError, wajib } = require('../helpers');

const KOLOM = `id_jadwal AS idJadwal, lokasi AS lokasi, petugas AS petugas,
  tanggal AS tanggal, waktu AS waktu, wilayah AS wilayah,
  dibuat_pada AS createdAt`;

// READ - GET /api/jadwal
router.get('/', asyncHandler(async (req, res) => {
  const [rows] = await db.query(`SELECT ${KOLOM} FROM jadwal_pusling ORDER BY tanggal DESC, waktu DESC`);
  res.json(rows);
}));

// CREATE - POST /api/jadwal
router.post('/', asyncHandler(async (req, res) => {
  wajib(req.body, ['lokasi', 'tanggal']);
  const b = req.body;
  const [hasil] = await db.query(
    `INSERT INTO jadwal_pusling (lokasi, petugas, tanggal, waktu, wilayah)
     VALUES (?, ?, ?, ?, ?)`,
    [b.lokasi.trim(), b.petugas || null, b.tanggal, b.waktu || null, b.wilayah || null],
  );
  res.status(201).json({ idJadwal: hasil.insertId, pesan: 'Jadwal berhasil ditambahkan.' });
}));

// UPDATE - PUT /api/jadwal/:id
router.put('/:id', asyncHandler(async (req, res) => {
  const b = req.body;
  await db.query(
    `UPDATE jadwal_pusling SET lokasi = ?, petugas = ?, tanggal = ?, waktu = ?, wilayah = ?
     WHERE id_jadwal = ?`,
    [b.lokasi, b.petugas || null, b.tanggal, b.waktu || null, b.wilayah || null, req.params.id],
  );
  res.json({ pesan: 'Jadwal berhasil diubah.', idJadwal: Number(req.params.id) });
}));

// DELETE - DELETE /api/jadwal/:id
router.delete('/:id', asyncHandler(async (req, res) => {
  const [hasil] = await db.query('DELETE FROM jadwal_pusling WHERE id_jadwal = ?', [req.params.id]);
  if (!hasil.affectedRows) throw new HttpError(404, 'Jadwal tidak ditemukan.');
  res.json({ pesan: 'Jadwal berhasil dihapus.', idJadwal: Number(req.params.id) });
}));

module.exports = router;
