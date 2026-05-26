import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('toko_yayang.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 6,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        phone TEXT,
        email TEXT,
        address TEXT,
        photo TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price INTEGER NOT NULL,
        category TEXT NOT NULL,
        image_url TEXT,
        description TEXT,
        specifications TEXT,
        advantages TEXT,
        unit TEXT DEFAULT 'pcs',
        stock INTEGER DEFAULT 100,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    await db.execute('''
      CREATE TABLE cart (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        quantity INTEGER DEFAULT 1,
        selected INTEGER DEFAULT 0,
        FOREIGN KEY (user_id) REFERENCES users(id),
        FOREIGN KEY (product_id) REFERENCES products(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        order_number TEXT NOT NULL,
        total_amount INTEGER NOT NULL,
        payment_method TEXT NOT NULL,
        payment_status TEXT DEFAULT 'pending',
        customer_name TEXT,
        customer_address TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE order_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        price INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        FOREIGN KEY (order_id) REFERENCES orders(id),
        FOREIGN KEY (product_id) REFERENCES products(id)
      )
    ''');
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE users ADD COLUMN photo TEXT');
    }
    // Versi 6: kosongkan image_url agar tidak ada gambar rusak
    if (oldVersion < 6) {
      await db.update('products', {'image_url': ''});
    }
  }

  // ─── SEED DATA PRODUK ─────────────────────────────────
  Future<void> seedProducts() async {
    final db = await database;
    final existing = await db.query('products', limit: 1);
    if (existing.isNotEmpty) return;

    final products = [
      {
        'name': 'Bata Merah',
        'price': 1500,
        'category': 'Bahan Bangunan',
        'image_url': '',
        'description': 'Bata merah pilihan dengan kualitas kuat dan presisi, cocok digunakan untuk berbagai kebutuhan konstruksi rumah maupun bangunan lainnya.',
        'specifications': 'Panjang: 20 cm\nLebar: 10 cm\nTebal: 5 cm',
        'advantages': 'Kuat dan tahan lama untuk dinding rumah\nUkuran presisi, memudahkan pemasangan\nDaya rekat baik dengan semen\nCocok untuk bangunan permanen maupun renovasi',
        'unit': 'lusin',
        'stock': 500,
      },
      {
        'name': 'Bata Hebel',
        'price': 7000,
        'category': 'Bahan Bangunan',
        'image_url': '',
        'description': 'Bata hebel (AAC Block) ringan dan presisi untuk konstruksi modern. Hemat mortar dan waktu pemasangan.',
        'specifications': 'Panjang: 60 cm\nLebar: 20 cm\nTebal: 10 cm',
        'advantages': 'Ringan, mudah dipasang\nIsolasi panas dan suara baik\nHemat mortar\nRamah lingkungan',
        'unit': 'pcs',
        'stock': 300,
      },
      {
        'name': 'Pasir 10 Kg',
        'price': 10000,
        'category': 'Bahan Bangunan',
        'image_url': '',
        'description': 'Pasir bangunan berkualitas, bersih dan bebas lumpur. Cocok untuk campuran semen dan plesteran.',
        'specifications': 'Berat: 10 Kg\nJenis: Pasir Bangunan\nKadar Air: < 5%',
        'advantages': 'Bersih dan bebas lumpur\nGranul seragam\nKuat campuran\nHarga terjangkau',
        'unit': 'sak',
        'stock': 200,
      },
      {
        'name': 'Semen 1 Kg',
        'price': 4000,
        'category': 'Bahan Bangunan',
        'image_url': '',
        'description': 'Semen kiloan berkualitas tinggi untuk berbagai keperluan konstruksi. Kuat, tahan lama, dan mudah digunakan.',
        'specifications': 'Berat: 1 Kg\nTipe: Portland Cement\nKekuatan: 42.5 MPa',
        'advantages': 'Kekuatan tinggi\nCepat mengering\nTahan cuaca\nCocok semua konstruksi',
        'unit': 'kg',
        'stock': 1000,
      },
      {
        'name': 'Mangkok Plastik',
        'price': 5000,
        'category': 'Alat Rumah Tangga',
        'image_url': '',
        'description': 'Mangkok plastik warna-warni berkualitas food grade. Aman untuk makanan dan minuman.',
        'specifications': 'Material: PP Food Grade\nKapasitas: 500ml\nWarna: Assorted',
        'advantages': 'Food grade aman\nTidak mudah pecah\nWarna menarik\nMudah dicuci',
        'unit': 'pcs',
        'stock': 150,
      },
      {
        'name': 'Piring Plastik',
        'price': 5000,
        'category': 'Alat Rumah Tangga',
        'image_url': '',
        'description': 'Piring plastik food grade, ringan dan tidak mudah pecah. Cocok untuk penggunaan sehari-hari.',
        'specifications': 'Material: PP Food Grade\nDiameter: 22 cm\nWarna: Assorted',
        'advantages': 'Ringan\nFood grade\nTahan banting\nMudah dibersihkan',
        'unit': 'pcs',
        'stock': 150,
      },
      {
        'name': 'Gelas Plastik',
        'price': 5000,
        'category': 'Alat Rumah Tangga',
        'image_url': '',
        'description': 'Gelas plastik warna-warni food grade. Aman untuk minuman panas maupun dingin.',
        'specifications': 'Material: PP Food Grade\nKapasitas: 300ml\nWarna: Assorted',
        'advantages': 'Food grade\nTahan panas\nWarna menarik\nEkonomis',
        'unit': 'pcs',
        'stock': 200,
      },
      {
        'name': 'Gayung Plastik',
        'price': 10000,
        'category': 'Alat Rumah Tangga',
        'image_url': '',
        'description': 'Gayung plastik berkualitas dengan gagang ergonomis. Tahan lama dan tidak mudah retak.',
        'specifications': 'Material: HDPE\nKapasitas: 1 Liter\nWarna: Assorted',
        'advantages': 'Gagang ergonomis\nTahan lama\nKapasitas besar\nAnti bocor',
        'unit': 'pcs',
        'stock': 100,
      },
      {
        'name': 'Paku Kayu',
        'price': 5000,
        'category': 'Bahan Bangunan',
        'image_url': '',
        'description': 'Paku kayu berkualitas tinggi, tahan karat. Cocok untuk berbagai keperluan pertukangan kayu.',
        'specifications': 'Material: Baja\nUkuran: 5 cm\nJumlah: ±50 pcs',
        'advantages': 'Anti karat\nKuat dan kokoh\nMudah dipalu\nPaket ekonomis',
        'unit': 'ons',
        'stock': 500,
      },
      {
        'name': 'Paku Beton',
        'price': 7000,
        'category': 'Bahan Bangunan',
        'image_url': '',
        'description': 'Paku beton hardened steel untuk pemasangan ke tembok atau beton. Ujung tajam dan keras.',
        'specifications': 'Material: Hardened Steel\nUkuran: 7 cm\nJumlah: ±30 pcs',
        'advantages': 'Hardened steel\nMasuk ke beton\nTajam dan presisi\nTahan lama',
        'unit': 'ons',
        'stock': 300,
      },
      {
        'name': 'Paku Rivet',
        'price': 15000,
        'category': 'Bahan Bangunan',
        'image_url': '',
        'description': 'Paku rivet aluminium untuk penyambungan material logam atau plastik tebal. Kuat dan tahan cuaca.',
        'specifications': 'Material: Aluminium\nDiameter: 4 mm\nPanjang: 10 mm\nJumlah: ±100 pcs',
        'advantages': 'Sambungan kuat\nTahan korosi\nMudah dipasang\nSerbaguna',
        'unit': 'pak',
        'stock': 200,
      },
    ];

    for (final product in products) {
      await db.insert('products', product);
    }
  }

  // ─── CRUD USERS ─────────────────────────────────────
  Future<int> insertUser(Map<String, dynamic> user) async {
    final db = await database;
    return await db.insert('users', user);
  }

  Future<Map<String, dynamic>?> getUserByUsername(String username) async {
    final db = await database;
    final result =
        await db.query('users', where: 'username = ?', whereArgs: [username]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<Map<String, dynamic>?> loginUser(
      String username, String password) async {
    final db = await database;
    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
    );
    return result.isNotEmpty ? result.first : null;
  }

  Future<int> updateUser(int id, Map<String, dynamic> data) async {
    final db = await database;
    return await db.update('users', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteUser(int id) async {
    final db = await database;
    return await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }

  // ─── CRUD PRODUCTS ──────────────────────────────────
  Future<List<Map<String, dynamic>>> getAllProducts() async {
    final db = await database;
    return await db.query('products', orderBy: 'name ASC');
  }

  Future<List<Map<String, dynamic>>> getProductsByCategory(
      String category) async {
    final db = await database;
    return await db
        .query('products', where: 'category = ?', whereArgs: [category]);
  }

  Future<Map<String, dynamic>?> getProductById(int id) async {
    final db = await database;
    final result =
        await db.query('products', where: 'id = ?', whereArgs: [id]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<List<Map<String, dynamic>>> searchProducts(String keyword) async {
    final db = await database;
    return await db.query(
      'products',
      where: 'name LIKE ? OR category LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%'],
    );
  }

  Future<int> insertProduct(Map<String, dynamic> product) async {
    final db = await database;
    return await db.insert('products', product);
  }

  Future<int> updateProduct(int id, Map<String, dynamic> data) async {
    final db = await database;
    return await db
        .update('products', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  // ─── CRUD CART ──────────────────────────────────────
  Future<List<Map<String, dynamic>>> getCartByUser(int userId) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT c.id as id, c.user_id, c.product_id, c.quantity, c.selected,
             p.name, p.price, p.image_url, p.unit
      FROM cart c
      JOIN products p ON c.product_id = p.id
      WHERE c.user_id = ?
    ''', [userId]);
  }

  Future<void> addToCart(int userId, int productId, int quantity) async {
    final db = await database;
    final existing = await db.query(
      'cart',
      where: 'user_id = ? AND product_id = ?',
      whereArgs: [userId, productId],
    );

    if (existing.isNotEmpty) {
      final currentQty = existing.first['quantity'] as int;
      await db.update(
        'cart',
        {'quantity': currentQty + quantity},
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    } else {
      await db.insert('cart', {
        'user_id': userId,
        'product_id': productId,
        'quantity': quantity,
        'selected': 0,
      });
    }
  }

  // ─────────────────────────────────────────────────────
  // updateCartQuantity — MINIMUM 1, tidak bisa hapus item
  // lewat fungsi ini. Untuk hapus gunakan deleteCartItem.
  // ─────────────────────────────────────────────────────
  Future<int> updateCartQuantity(int cartId, int quantity) async {
    final db = await database;

    // Paksa minimum 1 — tidak boleh 0 atau negatif
    final safeQty = quantity < 1 ? 1 : quantity;

    return await db.update(
      'cart',
      {'quantity': safeQty},
      where: 'id = ?',
      whereArgs: [cartId],
    );
  }

  Future<int> updateCartSelected(int cartId, int selected) async {
    final db = await database;
    return await db.update(
      'cart',
      {'selected': selected},
      where: 'id = ?',
      whereArgs: [cartId],
    );
  }

  Future<int> deleteCartItem(int cartId) async {
    final db = await database;
    return await db.delete('cart', where: 'id = ?', whereArgs: [cartId]);
  }

  Future<void> clearCart(int userId) async {
    final db = await database;
    await db.delete('cart', where: 'user_id = ?', whereArgs: [userId]);
  }

  // ─── CRUD ORDERS ────────────────────────────────────
  Future<int> createOrder(Map<String, dynamic> order) async {
    final db = await database;
    return await db.insert('orders', order);
  }

  Future<int> insertOrderItem(Map<String, dynamic> item) async {
    final db = await database;
    return await db.insert('order_items', item);
  }

  Future<Map<String, dynamic>?> getOrderById(int id) async {
    final db = await database;
    final result =
        await db.query('orders', where: 'id = ?', whereArgs: [id]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<List<Map<String, dynamic>>> getOrdersByUser(int userId) async {
    final db = await database;
    return await db.query('orders',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'created_at DESC');
  }

  Future<List<Map<String, dynamic>>> getOrderItems(int orderId) async {
    final db = await database;
    return await db
        .query('order_items', where: 'order_id = ?', whereArgs: [orderId]);
  }

  Future<int> updateOrderStatus(int orderId, String status) async {
    final db = await database;
    return await db.update(
      'orders',
      {'payment_status': status},
      where: 'id = ?',
      whereArgs: [orderId],
    );
  }

  String generateOrderNumber() {
    final now = DateTime.now();
    return '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}${now.millisecondsSinceEpoch % 10000}';
  }
}