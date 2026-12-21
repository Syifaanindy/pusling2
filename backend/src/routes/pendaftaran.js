// Transaksi pendaftaran pasien: idPasien berurutan (P00001...) dari tabel
// counters, nomor antrean hari itu (A-001...), dan total biaya dari harga
// layanan terpilih dihitung di server — sama seperti runTransaction lama
// di pendaftaran.dart, sekarang dalam satu transaksi MySQL.
const router = require('express').Router();
const db = require('../db');
const { asyncHandler, HttpError, wajib } = require('../helpers');

// CREATE - POST /api/pendaftaran
// Body: { nik, nama, umur, kategoriPasien, statusBPJS, layananIds[],
//         idUser, idJadwal|null, bb, tb, tekananDarah, catatanAwal }
router.post('/', asyncHandler(async (req, res) => {
  wajib(req.body, ['nama', 'umur', 'idUser']);
  const b = req.body;
  const layananIds = Array.isArray(b.layananIds) ? b.layananIds : [];

  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();

    // Counter idPasien (kunci baris supaya tidak bentrok antar pendaftaran).
    const [counterRows] = await conn.query(
      "SELECT last_number FROM counters WHERE nama = 'pasien' FOR UPDATE",
    );
    let nomorPasien = counterRows.length
      ? Number(counterRows[0].last_number) + 1
      : (await conn.query('SELECT COUNT(*) AS n FROM pasien'))[0][0].n + 1;

    let idPasien = `P${String(nomorPasien).padStart(5, '0')}`;
    let [cek] = await conn.query('SELECT id_pasien FROM pasien WHERE id_pasien = ?', [idPasien]);
    while (cek.length) {
      nomorPasien += 1;
      idPasien = `P${String(nomorPasien).padStart(5, '0')}`;
      [cek] = await conn.query('SELECT id_pasien FROM pasien WHERE id_pasien = ?', [idPasien]);
    }
    await conn.query(
      `INSERT INTO counters (nama, last_number) VALUES ('pasien', ?)
       ON DUPLICATE KEY UPDATE last_number = VALUES(last_number)`,
      [nomorPasien],
    );

    // Nomor antrean hari ini.
    const [hariIni] = await conn.query(
      'SELECT COUNT(*) AS n FROM pasien WHERE DATE(created_at) = CURDATE()',
    );
    const nomorAntrean = `A-${String(hariIni[0].n + 1).padStart(3, '0')}`;

    // Total biaya dari tabel layanan (tidak percaya hitungan klien).
    let totalBiaya = 0;
    if (layananIds.length) {
      const [layanan] = await conn.query(
        'SELECT harga_layanan FROM layanan WHERE id_layanan IN (?)', [layananIds],
      );
      totalBiaya = layanan.reduce((sum, l) => sum + Number(l.harga_layanan || 0), 0);
    }

    await conn.query(
      `INSERT INTO pasien (id_pasien, nik, nama, status_bpjs, umur, kategori_pasien, nomor_antrean, status)
       VALUES (?, ?, ?, ?, ?, ?, ?, 'Menunggu')`,
      [idPasien, (b.nik || '').replaceAll(' ', '') || null, b.nama.trim(),
       b.statusBPJS || null, Number(b.umur), b.kategoriPasien || null, nomorAntrean],
    );
    await conn.query(
      `INSERT INTO pendaftaran (id_pasien, id_jadwal, id_user, id_pelayanan)
       VALUES (?, ?, ?, ?)`,
      [idPasien, b.idJadwal || null, b.idUser, JSON.stringify(layananIds)],
    );
    const [pendaftaranRows] = await conn.query('SELECT LAST_INSERT_ID() AS id');
    const idPendaftaran = pendaftaranRows[0].id;
    await conn.query(
      'INSERT INTO transaksi (id_pendaftaran, id_user, total_biaya) VALUES (?, ?, ?)',
      [idPendaftaran, b.idUser, totalBiaya],
    );
    await conn.query(
      `INSERT INTO asesmen_awal (id_pendaftaran, id_pasien, bb, tb, tekanan_darah, catatan_awal)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [idPendaftaran, idPasien, b.bb ?? null, b.tb ?? null,
       b.tekananDarah || null, (b.catatanAwal || '').trim() || null],
    );

    await conn.commit();
    res.status(201).json({
      idPasien, idPendaftaran, nomorAntrean, totalBiaya,
      pesan: 'Pendaftaran berhasil disimpan.',
    });
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}));

// READ - GET /api/pendaftaran?idPasien=P00001  (dipakai editPendaftar)
router.get('/', asyncHandler(async (req, res) => {
  const idPasien = req.query.idPasien;
  const [rows] = await db.query(
    `SELECT p.id_pendaftaran AS idPendaftaran, p.id_pasien AS idPasien,
            p.id_jadwal AS idJadwal, p.id_user AS idUser,
            p.id_pelayanan AS idPelayanan, p.waktu_daftar AS waktuDaftar,
            pa.nik AS nik, pa.nama AS nama, pa.status_bpjs AS statusBPJS,
            pa.umur AS umur, pa.kategori_pasien AS kategoriPasien,
            pa.nomor_antrean AS nomorAntrean, pa.status AS status
       FROM pendaftaran p JOIN pasien pa ON pa.id_pasien = p.id_pasien
      WHERE p.id_pasien = ? ORDER BY p.waktu_daftar DESC LIMIT 1`,
    [idPasien],
  );
  if (!rows.length) throw new HttpError(404, 'Pendaftaran tidak ditemukan.');
  const r = rows[0];
  r.idPelayanan = typeof r.idPelayanan === 'string' ? JSON.parse(r.idPelayanan) : (r.idPelayanan ?? []);
  res.json(r);
}));

// UPDATE - PUT /api/pendaftaran/:idPasien (data pasien + asesmen awal)
router.put('/:idPasien', asyncHandler(async (req, res) => {
  const b = req.body;
  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    await conn.query(
      `UPDATE pasien SET nik = ?, nama = ?, status_bpjs = ?, umur = ?,
         kategori_pasien = ?, nomor_antrean = ?, status = ?
       WHERE id_pasien = ?`,
      [b.nik ?? null, b.nama, b.statusBPJS ?? null, Number(b.umur),
       b.kategoriPasien ?? null, b.nomorAntrean, b.status || 'Menunggu', req.params.idPasien],
    );
    if (b.layananIds !== undefined) {
      await conn.query(
        'UPDATE pendaftaran SET id_pelayanan = ? WHERE id_pasien = ?',
        [JSON.stringify(b.layananIds), req.params.idPasien],
      );
      // Hitung ulang total biaya transaksi dari layanan terpilih.
      let total = 0;
      if (Array.isArray(b.layananIds) && b.layananIds.length) {
        const [lay] = await conn.query(
          'SELECT harga_layanan FROM layanan WHERE id_layanan IN (?)', [b.layananIds],
        );
        total = lay.reduce((sum, l) => sum + Number(l.harga_layanan || 0), 0);
      }
      await conn.query(
        `UPDATE transaksi t JOIN pendaftaran p ON p.id_pendaftaran = t.id_pendaftaran
         SET t.total_biaya = ? WHERE p.id_pasien = ?`,
        [total, req.params.idPasien],
      );
    }
    if (b.idPendaftaran) {
      const [hasilAsesmen] = await conn.query(
        `UPDATE asesmen_awal SET bb = ?, tb = ?, tekanan_darah = ?, catatan_awal = ?
         WHERE id_pendaftaran = ?`,
        [b.bb ?? null, b.tb ?? null, b.tekananDarah || null, b.catatanAwal || null, b.idPendaftaran],
      );
      if (!hasilAsesmen.affectedRows) {
        await conn.query(
          `INSERT INTO asesmen_awal (id_pendaftaran, id_pasien, bb, tb, tekanan_darah, catatan_awal)
           VALUES (?, ?, ?, ?, ?, ?)`,
          [b.idPendaftaran, req.params.idPasien, b.bb ?? null, b.tb ?? null,
           b.tekananDarah || null, b.catatanAwal || null],
        );
      }
    }
    await conn.commit();
    res.json({ pesan: 'Pendaftaran berhasil diubah.', idPasien: req.params.idPasien });
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}));

module.exports = router;
