import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Chrome (Flutter Web): SQLite berjalan lewat WebAssembly dan datanya
/// disimpan di IndexedDB browser. Sebelum dipakai, jalankan sekali:
///   dart run sqflite_common_ffi_web:setup
DatabaseFactory pilihDatabaseFactory() => databaseFactoryFfiWeb;
