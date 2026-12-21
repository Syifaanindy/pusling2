// Pasien: daftar antrean (READ), detail (READ), ubah data/status (UPDATE).
const router = require('express').Router();
const db = require('../db');
const { asyncHandler, HttpError, wajib } = require('../helpers');

const KOLOM = `id_pasien AS idPasien, nik AS nik, nama AS nama,
  status_bpjs AS statusBPJS, umur AS umur, kategori_pasien AS kategoriPasien,
  nomor_antrean AS nomorAntrean, status AS status, created_at AS createdAt`;

// READ - GET /api/pasien?status=Menunggu (kosong = semua, terbaru dulu)
router.get('/', asyncHandler(async (req, res) => {
  const params = [];
  let where = '';
  if (req.query.status) { where = 'WHERE status = ?'; params.push(req.query.status); }
  const [rows] = await db.query(
    `SELECT ${KOLOM} FROM pasien ${where} ORDER BY created_at DESC`, params,
  );
  res.json(rows);
}));

// READ - GET /api/pasien/:id
router.get('/:id', asyncHandler(async (req, res) => {
  const [rows] = await db.query(`SELECT ${KOLOM} FROM pasien WHERE id_pasien = ?`, [req.params.id]);
  if (!rows.length) throw new HttpError(404, 'Pasien tidak ditemukan.');
  res.json(rows[0]);
}));

// READ - GET /api/pasien/:id/asesmen  (asesmen awal terakhir pasien)
router.get('/:id/asesmen', asyncHandler(async (req, res) => {
  const [rows] = await db.query(
    `SELECT id_asesmen AS idAsesmen, id_pendaftaran AS idPendaftaran,
            id_pasien AS idPasien, bb AS bb, tb AS tb,
            tekanan_darah AS tekananDarah, catatan_awal AS catatanAwal,
            created_at AS createdAt
       FROM asesmen_awal WHERE id_pasien = ? ORDER BY created_at DESC LIMIT 1`,
    [req.params.id],
  );
  if (!rows.length) throw new HttpError(404, 'Asesmen awal tidak ditemukan.');
  res.json(rows[0]);
}));

// UPDATE - PUT /api/pasien/:id  (body boleh berisi field mana pun yang diubah)
router.put('/:id', asyncHandler(async (req, res) => {
  const b = req.body;
  const kolomBoleh = {
    nik: 'nik', nama: 'nama', statusBPJS: 'status_bpjs', umur: 'umur',
    kategoriPasien: 'kategori_pasien', nomorAntrean: 'nomor_antrean', status: 'status',
  };
  const set = [];
  const params = [];
  for (const [kunciApi, kolomDb] of Object.entries(kolomBoleh)) {
    if (b[kunciApi] !== undefined) { set.push(`${kolomDb} = ?`); params.push(b[kunciApi]); }
  }
  if (!set.length) throw new HttpError(400, 'Tidak ada field yang diubah.');
  params.push(req.params.id);
  const [hasil] = await db.query(`UPDATE pasien SET ${set.join(', ')} WHERE id_pasien = ?`, params);
  if (!hasil.affectedRows) throw new HttpError(404, 'Pasien tidak ditemukan.');
  res.json({ pesan: 'Pasien berhasil diubah.', idPasien: req.params.id, ...b });
}));

module.exports = router;
