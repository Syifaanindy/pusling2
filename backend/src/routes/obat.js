// Obat master + stok: daftar (aktif/nonaktif, stok terakhir digabung),
// tambah (obat + stok awal dalam satu transaksi), ubah, aktif/nonaktif, hapus.
const router = require('express').Router();
const db = require('../db');
const { asyncHandler, HttpError, wajib } = require('../helpers');

// READ - GET /api/obat?aktif=1 (1=aktif, 0=nonaktif, tanpa param=semua)
router.get('/', asyncHandler(async (req, res) => {
  const params = [];
  let where = '';
  if (req.query.aktif === '1' || req.query.aktif === '0') {
    where = 'WHERE o.status_aktif = ?';
    params.push(Number(req.query.aktif));
  }
  const [rows] = await db.query(
    `SELECT o.id_obat AS idObat, o.kode_kfa AS kodeKFA, o.nama_obat AS namaObat,
            o.harga AS harga, o.berat AS berat, o.bentuk AS bentuk,
            o.status_aktif AS statusAktif,
            s.stok_awal AS stokAwal, s.stok_akhir AS stokAkhir
       FROM obat o
       LEFT JOIN stok_obat s ON s.id_stok_obat = (
         SELECT id_stok_obat FROM stok_obat WHERE id_obat = o.id_obat
         ORDER BY dibuat_pada DESC LIMIT 1)
       ${where} ORDER BY o.nama_obat ASC`,
    params,
  );
  for (const r of rows) r.statusAktif = !!r.statusAktif;
  res.json(rows);
}));

// CREATE - POST /api/obat  {kodeKFA,namaObat,harga,berat,bentuk,stokAwal,idJadwal,idUser}
router.post('/', asyncHandler(async (req, res) => {
  wajib(req.body, ['namaObat']);
  const b = req.body;
  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const [hasil] = await conn.query(
      `INSERT INTO obat (kode_kfa, nama_obat, harga, berat, bentuk, status_aktif)
       VALUES (?, ?, ?, ?, ?, 1)`,
      [b.kodeKFA || null, b.namaObat.trim(), b.harga ?? null, b.berat || null, b.bentuk || null],
    );
    const idObat = hasil.insertId;
    await conn.query(
      `INSERT INTO stok_obat (id_obat, id_jadwal, id_user, stok_awal, stok_akhir)
       VALUES (?, ?, ?, ?, ?)`,
      [idObat, b.idJadwal || null, b.idUser || null,
       Number(b.stokAwal || 0), Number(b.stokAwal || 0)],
    );
    await conn.commit();
    res.status(201).json({ idObat, pesan: 'Obat berhasil ditambahkan.' });
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}));

// UPDATE - PUT /api/obat/:id  (field master obat dan/atau stokAkhir)
router.put('/:id', asyncHandler(async (req, res) => {
  const b = req.body;
  const kolomBoleh = {
    kodeKFA: 'kode_kfa', namaObat: 'nama_obat', harga: 'harga',
    berat: 'berat', bentuk: 'bentuk',
  };
  const set = [];
  const params = [];
  for (const [kunciApi, kolomDb] of Object.entries(kolomBoleh)) {
    if (b[kunciApi] !== undefined) { set.push(`${kolomDb} = ?`); params.push(b[kunciApi]); }
  }
  if (set.length) {
    await db.query(`UPDATE obat SET ${set.join(', ')} WHERE id_obat = ?`, [...params, req.params.id]);
  }
  if (b.stokAkhir !== undefined) {
    await db.query(
      `UPDATE stok_obat SET stok_akhir = ? WHERE id_obat = ?
       ORDER BY dibuat_pada DESC LIMIT 1`,
      [Number(b.stokAkhir), req.params.id],
    );
  }
  res.json({ pesan: 'Obat berhasil diubah.', idObat: Number(req.params.id) });
}));

// UPDATE - PUT /api/obat/:id/status-aktif  {statusAktif: bool}
router.put('/:id/status-aktif', asyncHandler(async (req, res) => {
  await db.query('UPDATE obat SET status_aktif = ? WHERE id_obat = ?', [
    req.body.statusAktif ? 1 : 0, req.params.id,
  ]);
  res.json({ pesan: 'Status obat berhasil diubah.', idObat: Number(req.params.id) });
}));

// DELETE - DELETE /api/obat/:id  (stoknya ikut terhapus via ON DELETE CASCADE)
router.delete('/:id', asyncHandler(async (req, res) => {
  const [hasil] = await db.query('DELETE FROM obat WHERE id_obat = ?', [req.params.id]);
  if (!hasil.affectedRows) throw new HttpError(404, 'Obat tidak ditemukan.');
  res.json({ pesan: 'Obat berhasil dihapus.', idObat: Number(req.params.id) });
}));

module.exports = router;
