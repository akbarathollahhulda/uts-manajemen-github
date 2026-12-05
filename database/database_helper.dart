import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  // Membuat database helper menjadi satu instance
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  // Mengakses database
  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  // Membuat database
  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final pathDatabase = join(databasePath, 'warung_bu_sri.db');

    return await openDatabase(
      pathDatabase,
      version: 1,
      onCreate: _createDatabase,
    );
  }

  // Membuat tabel
  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price INTEGER NOT NULL,
        stock INTEGER NOT NULL DEFAULT 0,
        category TEXT NOT NULL DEFAULT 'Umum'
      )
    ''');

    await db.execute('''
      CREATE TABLE sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        total INTEGER NOT NULL,
        payment_method TEXT NOT NULL,
        paid_amount INTEGER NOT NULL,
        change_amount INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sale_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL,
        product_id INTEGER,
        product_name TEXT NOT NULL,
        price INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        subtotal INTEGER NOT NULL,
        FOREIGN KEY (sale_id) REFERENCES sales(id)
      )
    ''');
  }

  // =========================
  // PRODUK
  // =========================

  // Menambahkan produk
  Future<int> insertProduct(Map<String, dynamic> product) async {
    final db = await database;

    return await db.insert(
      'products',
      product,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Mengambil semua produk
  Future<List<Map<String, dynamic>>> getProducts() async {
    final db = await database;

    return await db.query('products', orderBy: 'name ASC');
  }

  // Mengambil produk berdasarkan ID
  Future<Map<String, dynamic>?> getProductById(int id) async {
    final db = await database;

    final result = await db.query('products', where: 'id = ?', whereArgs: [id]);

    if (result.isNotEmpty) {
      return result.first;
    }

    return null;
  }

  // Mengubah data produk
  Future<int> updateProduct(int id, Map<String, dynamic> product) async {
    final db = await database;

    return await db.update(
      'products',
      product,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Menghapus produk
  Future<int> deleteProduct(int id) async {
    final db = await database;

    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  // Menghitung jumlah produk
  Future<int> getProductCount() async {
    final db = await database;

    final result = await db.rawQuery('SELECT COUNT(*) AS total FROM products');

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // Menghitung produk dengan stok sedikit
  Future<int> getLowStockCount() async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM products WHERE stock <= 5',
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }

  // =========================
  // TRANSAKSI PENJUALAN
  // =========================

  // Menyimpan transaksi dan mengurangi stok secara bersamaan
  Future<int> createSale({
    required List<Map<String, dynamic>> items,
    required int total,
    required String paymentMethod,
    required int paidAmount,
  }) async {
    final db = await database;

    if (items.isEmpty) {
      throw Exception('Keranjang belanja masih kosong');
    }

    if (paidAmount < total) {
      throw Exception('Pembayaran kurang');
    }

    return await db.transaction((txn) async {
      int calculatedTotal = 0;

      // Validasi setiap barang dan stok
      for (final item in items) {
        final productId = item['product_id'] as int;
        final quantity = item['quantity'] as int;

        if (quantity <= 0) {
          throw Exception('Jumlah produk tidak valid');
        }

        final result = await txn.query(
          'products',
          where: 'id = ?',
          whereArgs: [productId],
        );

        if (result.isEmpty) {
          throw Exception('Produk tidak ditemukan');
        }

        final stock = result.first['stock'] as int;
        final productName = result.first['name'];

        if (stock < quantity) {
          throw Exception('Stok $productName tidak mencukupi');
        }

        calculatedTotal += (item['price'] as int) * quantity;
      }

      // Memastikan total sesuai dengan isi keranjang
      if (calculatedTotal != total) {
        throw Exception('Total transaksi tidak sesuai');
      }

      // Menyimpan transaksi utama
      final saleId = await txn.insert('sales', {
        'total': total,
        'payment_method': paymentMethod,
        'paid_amount': paidAmount,
        'change_amount': paidAmount - total,
        'created_at': DateTime.now().toIso8601String(),
      });

      // Menyimpan detail barang dan mengurangi stok
      for (final item in items) {
        final productId = item['product_id'] as int;
        final quantity = item['quantity'] as int;
        final price = item['price'] as int;
        final productName = item['product_name'] as String;
        final subtotal = price * quantity;

        await txn.insert('sale_items', {
          'sale_id': saleId,
          'product_id': productId,
          'product_name': productName,
          'price': price,
          'quantity': quantity,
          'subtotal': subtotal,
        });

        final updated = await txn.rawUpdate(
          '''
          UPDATE products
          SET stock = stock - ?
          WHERE id = ? AND stock >= ?
          ''',
          [quantity, productId, quantity],
        );

        if (updated != 1) {
          throw Exception('Gagal mengurangi stok $productName');
        }
      }

      return saleId;
    });
  }

  // Mengambil seluruh riwayat penjualan
  Future<List<Map<String, dynamic>>> getSales() async {
    final db = await database;

    return await db.query('sales', orderBy: 'created_at DESC');
  }

  // Mengambil detail barang pada suatu transaksi
  Future<List<Map<String, dynamic>>> getSaleItems(int saleId) async {
    final db = await database;

    return await db.query(
      'sale_items',
      where: 'sale_id = ?',
      whereArgs: [saleId],
      orderBy: 'id ASC',
    );
  }

  // Menghitung total penjualan hari ini
  Future<int> getTodaySalesTotal() async {
    final db = await database;

    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = start.add(const Duration(days: 1));

    final result = await db.rawQuery(
      '''
      SELECT SUM(total) AS total
      FROM sales
      WHERE created_at >= ? AND created_at < ?
      ''',
      [start.toIso8601String(), end.toIso8601String()],
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }
}
