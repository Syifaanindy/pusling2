// Resep & rekam medis: buat resep (sekalian kurangi stok + ubah status
// pasien, dalam satu transaksi), daftar resep, ubah status resep,
// simpan/daftar rekam medis.
const router = require('express').Router();
const db = require('../db');
const { asyncHandler, HttpError, wajib } = require('../helpers');

// CREATE - POST /api/resep
// Body: { idPasien, idDokter, idJadwal, nomorAntrean, namaPasien,
//         catatan, statusResep, obatList: [{idObat, namaObat, jumlah, ...}] }
router.post('/', asyncHandler(async (req, res) => {
  wajib(req.body, ['idPasien']);
  const b = req.body;
  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const [hasil] = await conn.query(
      `INSERT INTO resep (id_pasien, id_dokter, id_jadwal, nomor_antrean, nama_pasien,
         catatan, status_resep, obat_list)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [b.idPasien, b.idDokter || null, b.idJadwal || null, b.nomorAntrean || null,
       b.namaPasien || null, b.catatan || null, b.statusResep || 'menunggu',
       JSON.stringify(b.obatList || [])],
    );
    // Kurangi stok_akhir obat yang diresepkan (stok terakhir per obat).
    for (const item of b.obatList || []) {
      if (!item.idObat) continue;
      await conn.query(
        `UPDATE stok_obat SET stok_akhir = GREATEST(stok_akhir - ?, 0)
         WHERE id_obat = ? ORDER BY dibuat_pada DESC LIMIT 1`,
        [Number(item.jumlah || 0), item.idObat],
      );
    }
    await conn.query('UPDATE pasien SET status = ? WHERE id_pasien = ?', [
      b.statusPasien || 'Diperiksa', b.idPasien,
    ]);
    await conn.commit();
    res.status(201).json({ idResep: hasil.insertId, pesan: 'Resep berhasil disimpan.' });
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}));

// READ - GET /api/resep?statusResep=menunggu&idPasien=P00001
router.get('/', asyncHandler(async (req, res) => {
  const where = [];
  const params = [];
  if (req.query.statusResep) { where.push('status_resep = ?'); params.push(req.query.statusResep); }
  if (req.query.idPasien) { where.push('id_pasien = ?'); params.push(req.query.idPasien); }
  const [rows] = await db.query(
    `SELECT id_resep AS idResep, id_pasien AS idPasien, id_dokter AS idDokter,
            id_jadwal AS idJadwal, nomor_antrean AS nomorAntrean,
            nama_pasien AS namaPasien, catatan AS catatan,
            status_resep AS statusResep, obat_list AS obatList,
            dibuat_pada AS createdAt
       FROM resep ${where.length ? 'WHERE ' + where.join(' AND ') : ''}
       ORDER BY dibuat_pada DESC`,
    params,
  );
  for (const r of rows) {
    r.obatList = typeof r.obatList === 'string' ? JSON.parse(r.obatList) : (r.obatList ?? []);
  }
  res.json(rows);
}));

// UPDATE - PUT /api/resep/:id/status  {statusResep}
router.put('/:id/status', asyncHandler(async (req, res) => {
  await db.query('UPDATE resep SET status_resep = ? WHERE id_resep = ?', [
    req.body.statusResep, req.params.id,
  ]);
  res.json({ pesan: 'Status resep berhasil diubah.', idResep: Number(req.params.id) });
}));

// CREATE - POST /api/resep/rekam-medis  (body bebas disimpan sebagai JSON)
router.post('/rekam-medis', asyncHandler(async (req, res) => {
  wajib(req.body, ['idPasien']);
  const b = req.body;
  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const [hasil] = await conn.query(
      `INSERT INTO rekam_medis (id_pasien, nomor_antrean, nama_pasien, data)
       VALUES (?, ?, ?, ?)`,
      [b.idPasien, b.nomorAntrean || null, b.namaPasien || null, JSON.stringify(b)],
    );
    await conn.query('UPDATE pasien SET status = ? WHERE id_pasien = ?', [
      b.statusPasien || 'Diperiksa', b.idPasien,
    ]);
    await conn.commit();
    res.status(201).json({ idRekamMedis: hasil.insertId, pesan: 'Rekam medis berhasil disimpan.' });
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}));

// READ - GET /api/resep/rekam-medis?idPasien=P00001
router.get('/rekam-medis', asyncHandler(async (req, res) => {
  const [rows] = await db.query(
    `SELECT id_rekam_medis AS idRekamMedis, id_pasien AS idPasien,
            nomor_antrean AS nomorAntrean, nama_pasien AS namaPasien,
            data AS data, dibuat_pada AS createdAt
       FROM rekam_medis WHERE id_pasien = ? ORDER BY dibuat_pada DESC`,
    [req.query.idPasien],
  );
  for (const r of rows) r.data = typeof r.data === 'string' ? JSON.parse(r.data) : r.data;
  res.json(rows);
}));

// DELETE - DELETE /api/resep/rekam-medis/:id
router.delete('/rekam-medis/:id', asyncHandler(async (req, res) => {
  const [hasil] = await db.query('DELETE FROM rekam_medis WHERE id_rekam_medis = ?', [req.params.id]);
  if (!hasil.affectedRows) throw new HttpError(404, 'Rekam medis tidak ditemukan.');
  res.json({ pesan: 'Rekam medis berhasil dihapus.', idRekamMedis: Number(req.params.id) });
}));

module.exports = router;
