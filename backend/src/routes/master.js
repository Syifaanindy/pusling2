// Data master: layanan (CRUD) dan statistik untuk dashboard.
const router = require('express').Router();
const db = require('../db');
const { asyncHandler, HttpError, wajib } = require('../helpers');

const KOLOM_LAYANAN = `id_layanan AS idLayanan, nama_layanan AS namaLayanan,
  harga_layanan AS hargaLayanan, kategori AS kategori`;

// READ - GET /api/layanan
router.get('/layanan', asyncHandler(async (req, res) => {
  const [rows] = await db.query(`SELECT ${KOLOM_LAYANAN} FROM layanan ORDER BY nama_layanan ASC`);
  res.json(rows);
}));

// CREATE - POST /api/layanan
router.post('/layanan', asyncHandler(async (req, res) => {
  wajib(req.body, ['namaLayanan']);
  const [hasil] = await db.query(
    'INSERT INTO layanan (nama_layanan, harga_layanan, kategori) VALUES (?, ?, ?)',
    [req.body.namaLayanan.trim(), Number(req.body.hargaLayanan || 0), req.body.kategori || null],
  );
  res.status(201).json({ idLayanan: hasil.insertId, pesan: 'Layanan berhasil ditambahkan.' });
}));

// UPDATE - PUT /api/layanan/:id
router.put('/layanan/:id', asyncHandler(async (req, res) => {
  await db.query(
    'UPDATE layanan SET nama_layanan = ?, harga_layanan = ?, kategori = ? WHERE id_layanan = ?',
    [req.body.namaLayanan, Number(req.body.hargaLayanan || 0), req.body.kategori || null, req.params.id],
  );
  res.json({ pesan: 'Layanan berhasil diubah.', idLayanan: Number(req.params.id) });
}));

// DELETE - DELETE /api/layanan/:id
router.delete('/layanan/:id', asyncHandler(async (req, res) => {
  const [hasil] = await db.query('DELETE FROM layanan WHERE id_layanan = ?', [req.params.id]);
  if (!hasil.affectedRows) throw new HttpError(404, 'Layanan tidak ditemukan.');
  res.json({ pesan: 'Layanan berhasil dihapus.', idLayanan: Number(req.params.id) });
}));

// READ - GET /api/statistik  (angka-angka dashboard semua peran)
router.get('/statistik', asyncHandler(async (req, res) => {
  const hitung = async (sql) => (await db.query(sql))[0][0].n;
  res.json({
    totalPasien: await hitung('SELECT COUNT(*) AS n FROM pasien'),
    pasienHariIni: await hitung('SELECT COUNT(*) AS n FROM pasien WHERE DATE(created_at) = CURDATE()'),
    pasienMenunggu: await hitung("SELECT COUNT(*) AS n FROM pasien WHERE status = 'Menunggu'"),
    pasienDiperiksa: await hitung("SELECT COUNT(*) AS n FROM pasien WHERE status = 'Diperiksa'"),
    pasienSelesai: await hitung("SELECT COUNT(*) AS n FROM pasien WHERE status = 'Selesai'"),
    resepMenunggu: await hitung("SELECT COUNT(*) AS n FROM resep WHERE status_resep = 'menunggu'"),
    obatAktif: await hitung('SELECT COUNT(*) AS n FROM obat WHERE status_aktif = 1'),
    obatNonaktif: await hitung('SELECT COUNT(*) AS n FROM obat WHERE status_aktif = 0'),
    totalJadwal: await hitung('SELECT COUNT(*) AS n FROM jadwal_pusling'),
    totalLayanan: await hitung('SELECT COUNT(*) AS n FROM layanan'),
  });
}));

module.exports = router;
