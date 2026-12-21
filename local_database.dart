import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'namaa.db');
    _db = await openDatabase(path, version: 4, onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE products(
          id TEXT PRIMARY KEY, name TEXT NOT NULL, sku TEXT,
          category TEXT, purchase_price INTEGER NOT NULL DEFAULT 0,
          selling_price INTEGER NOT NULL, quantity REAL NOT NULL DEFAULT 0,
          low_stock_threshold REAL NOT NULL DEFAULT 0,
          updated_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE sales(
          id TEXT PRIMARY KEY, invoice_no TEXT NOT NULL,
          total INTEGER NOT NULL, paid INTEGER NOT NULL,
          payment_status TEXT NOT NULL, created_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE sale_items(
          id TEXT PRIMARY KEY, sale_id TEXT NOT NULL,
          product_id TEXT NOT NULL, product_name TEXT NOT NULL,
          quantity REAL NOT NULL, unit_price INTEGER NOT NULL,
          unit_cost INTEGER NOT NULL DEFAULT 0, line_total INTEGER NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE purchases(
          id TEXT PRIMARY KEY, supplier_name TEXT,
          total INTEGER NOT NULL, paid INTEGER NOT NULL,
          created_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE expenses(
          id TEXT PRIMARY KEY, category TEXT NOT NULL,
          amount INTEGER NOT NULL, note TEXT, created_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE customers(
          id TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT,
          created_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE debts(
          id TEXT PRIMARY KEY, party_name TEXT NOT NULL,
          party_type TEXT NOT NULL, amount INTEGER NOT NULL,
          direction TEXT NOT NULL, note TEXT, created_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE sync_queue(
          id TEXT PRIMARY KEY, table_name TEXT NOT NULL,
          record_id TEXT NOT NULL, operation TEXT NOT NULL,
          payload TEXT NOT NULL, created_at TEXT NOT NULL,
          attempts INTEGER NOT NULL DEFAULT 0
        )
      ''');
      await db.execute('''CREATE TABLE purchase_items(
        id TEXT PRIMARY KEY, purchase_id TEXT NOT NULL, product_id TEXT NOT NULL,
        product_name TEXT NOT NULL, quantity REAL NOT NULL, unit_cost INTEGER NOT NULL,
        line_total INTEGER NOT NULL
      )''');
      await db.execute('''CREATE TABLE debt_payments(
        id TEXT PRIMARY KEY, debt_id TEXT NOT NULL, amount INTEGER NOT NULL,
        note TEXT, created_at TEXT NOT NULL
      )''');
      await db.execute('CREATE INDEX idx_debt_payments_debt ON debt_payments(debt_id)');
      await db.execute('CREATE INDEX idx_products_name ON products(name)');
      await db.execute('CREATE INDEX idx_sales_created ON sales(created_at)');
    }, onUpgrade: (db, oldVersion, newVersion) async {
      if (oldVersion < 2) {
        await db.execute('''CREATE TABLE purchase_items(
          id TEXT PRIMARY KEY, purchase_id TEXT NOT NULL, product_id TEXT NOT NULL,
          product_name TEXT NOT NULL, quantity REAL NOT NULL, unit_cost INTEGER NOT NULL,
          line_total INTEGER NOT NULL
        )''');
      }
      if (oldVersion < 3) {
        await db.execute('''CREATE TABLE debt_payments(
          id TEXT PRIMARY KEY, debt_id TEXT NOT NULL, amount INTEGER NOT NULL,
          note TEXT, created_at TEXT NOT NULL
        )''');
        await db.execute('CREATE INDEX idx_debt_payments_debt ON debt_payments(debt_id)');
      }
      if (oldVersion < 4) {
        // Historical sales cannot be reconstructed reliably; keep them at zero
        // and flag them in reports rather than applying today's purchase price.
        await db.execute('ALTER TABLE sale_items ADD COLUMN unit_cost INTEGER NOT NULL DEFAULT 0');
      }
    });
    return _db!;
  }
}
