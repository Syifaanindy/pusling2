// Fungsi bantu yang dipakai bersama oleh semua route (sama seperti EMBIM).

// Membungkus handler async supaya error otomatis diteruskan ke
// error handler Express (tidak perlu try/catch di setiap route).
const asyncHandler = (fn) => (req, res, next) =>
  Promise.resolve(fn(req, res, next)).catch(next);

// Error dengan kode HTTP tertentu (misalnya 400 atau 404).
class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

// Memastikan field wajib ada di body request.
function wajib(body, fields) {
  const kosong = fields.filter(
    (f) => body[f] === undefined || body[f] === null || body[f] === '',
  );
  if (kosong.length) {
    throw new HttpError(400, `Field wajib belum diisi: ${kosong.join(', ')}`);
  }
}

module.exports = { asyncHandler, HttpError, wajib };
