import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DbHelper {
  // Membuat singleton pattern agar koneksi database efisien
  static final DbHelper _instance = DbHelper._internal();
  static Database? _database;

  factory DbHelper() => _instance;

  DbHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    // Menentukan lokasi penyimpanan file database di memori perangkat
    String path = join(await getDatabasesPath(), 'kasir_restoran.db');

    // Membuka database dan membuat tabel jika belum ada
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  // Fungsi untuk membuat 5 tabel
  Future<void> _onCreate(Database db, int version) async {
    // Tabel Kategori
    await db.execute('''
      CREATE TABLE kategori (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_kategori TEXT NOT NULL
      )
    ''');

    // Tabel Menu
    await db.execute('''
      CREATE TABLE menu (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_kategori INTEGER,
        nama_menu TEXT NOT NULL,
        harga INTEGER NOT NULL,
        FOREIGN KEY (id_kategori) REFERENCES kategori (id) ON DELETE SET NULL
      )
    ''');

// Tabel Transaksi
    await db.execute('''
      CREATE TABLE transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_kasir INTEGER,
        nama_customer TEXT, 
        tanggal TEXT NOT NULL,
        total_harga INTEGER NOT NULL,
        FOREIGN KEY (id_kasir) REFERENCES kasir (id) ON DELETE SET NULL
      )
    ''');

    // Tabel Detail Transaksi
    await db.execute('''
      CREATE TABLE detail_transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER,
        id_menu INTEGER,
        jumlah INTEGER NOT NULL,
        subtotal INTEGER NOT NULL,
        FOREIGN KEY (id_transaksi) REFERENCES transaksi (id) ON DELETE CASCADE,
        FOREIGN KEY (id_menu) REFERENCES menu (id) ON DELETE RESTRICT
      )
    ''');

    // Tabel akun admin
    await db.execute('''
      CREATE TABLE kasir (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL,
        password TEXT NOT NULL
      )
    ''');

    // akun admin default secara otomatis saat database pertama dibuat
    await db.insert('kasir', {
      'username': 'admin',
      'password': '123'
    });
  }

  // Fungsi untuk mengecek apakah username dan password cocok
  Future<bool> loginKasir(String username, String password) async {
    Database db = await database;
    List<Map<String, dynamic>> result = await db.query(
      'kasir',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
    );
    // Jika hasilnya ada (tidak kosong), berarti login berhasil
    return result.isNotEmpty;
  }

  // FUNGSI CRUD UNTUK TABEL MENU
  // 1. Tambah Menu Baru (Create)
  Future<int> insertMenu(Map<String, dynamic> row) async {
    Database db = await database;
    // Mengembalikan nilai ID dari baris yang baru saja dimasukkan
    return await db.insert('menu', row); 
  }

  // 2. Ambil Semua Daftar Menu (Read)
  Future<List<Map<String, dynamic>>> getMenus() async {
    Database db = await database;
    // Mengambil semua data dari tabel 'menu'
    return await db.query('menu');
  }

  // 3. Update Menu (Opsional untuk nanti)
  Future<int> updateMenu(Map<String, dynamic> row) async {
    Database db = await database;
    int id = row['id'];
    return await db.update('menu', row, where: 'id = ?', whereArgs: [id]);
  }

  // 4. Hapus Menu (Opsional untuk nanti)
  Future<int> deleteMenu(int id) async {
    Database db = await database;
    return await db.delete('menu', where: 'id = ?', whereArgs: [id]);
  }



  // FUNGSI UNTUK TRANSAKSI & RIWAYAT
  // 1. Simpan Transaksi Utama (Mengembalikan ID Transaksi yang baru dibuat)
  Future<int> insertTransaksi(Map<String, dynamic> row) async {
    Database db = await database;
    return await db.insert('transaksi', row);
  }

  // 2. Simpan Detail Item yang Dipesan
  Future<int> insertDetailTransaksi(Map<String, dynamic> row) async {
    Database db = await database;
    return await db.insert('detail_transaksi', row);
  }

  // 3. Ambil Semua Riwayat Transaksi (Diurutkan dari yang terbaru)
  Future<List<Map<String, dynamic>>> getRiwayatTransaksi() async {
    Database db = await database;
    return await db.query('transaksi', orderBy: 'id DESC');
  }

  // Fungsi untuk mengambil detail menu apa saja yang dibeli di sebuah transaksi
  Future<List<Map<String, dynamic>>> getDetailTransaksi(int idTransaksi) async {
    Database db = await database;
    return await db.rawQuery('''
      SELECT dt.jumlah, dt.subtotal, m.nama_menu
      FROM detail_transaksi dt
      JOIN menu m ON dt.id_menu = m.id
      WHERE dt.id_transaksi = ?
    ''', [idTransaksi]);
  }
}