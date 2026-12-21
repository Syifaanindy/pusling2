// Uji API sederhana: health check + login akun contoh.
// Jalankan: nyalakan MySQL (XAMPP) dan backend dulu, lalu `npm test`.
// PORT boleh diganti lewat env, contoh: PORT=3100 npm test
const base = `http://127.0.0.1:${process.env.PORT || 3000}/api`;

async function cek(nama, janji) {
  try {
    const hasil = await janji();
    console.log(`OK   ${nama}: ${JSON.stringify(hasil).slice(0, 120)}`);
  } catch (e) {
    console.log(`GAGAL ${nama}: ${e.message}`);
    process.exitCode = 1;
  }
}

(async () => {
  await cek('GET /api', async () => {
    const r = await fetch(base);
    if (!r.ok) throw new Error(`HTTP ${r.status}`);
    return r.json();
  });
  await cek('POST /auth/login petugas', async () => {
    const r = await fetch(`${base}/auth/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        email: 'petugas@pusling.id',
        kata_sandi: 'petugas123',
        role: 'petugas',
      }),
    });
    const body = await r.json();
    if (!r.ok) throw new Error(body.pesan || `HTTP ${r.status}`);
    return { id_pengguna: body.id_pengguna, role: body.role };
  });
})();
