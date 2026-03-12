import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseHelper {
  // Singleton pattern to ensure only one database connection exists
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }
Future<List<Map<String, dynamic>>> getHierarchy() async {
  final db = await instance.database;
  // We sort by parent_id to keep the structure somewhat logical
  return await db.query('cleaning_items', orderBy: 'parent_id ASC, id ASC');
}
Future<void> markAsCleaned(int id) async {
  final db = await instance.database;
  final String now = DateTime.now().toIso8601String();
  
  await db.update(
    'cleaning_items',
    {'last_cleaned': now},
    where: 'id = ?',
    whereArgs: [id],
  );
  
  //print("DBA LOG: Updated item $id. Last cleaned at $now");
}
  Future<Database> _initDB() async {
    // FORCE a local path to bypass OneDrive completely
    const String localFolder = r'C:\Dev\Data\CleaningApp_Data';
    const String dbName = 'cleaning_tasks.db';
    final String path = join(localFolder, dbName);

    // Ensure the physical directory exists on the C: drive
    final directory = Directory(localFolder);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
      //("DBA LOG: Created new local directory at $localFolder");
    }

    //print("DBA LOG: Attempting to open database at: $path");

    // Initialize FFI for Windows
    sqfliteFfiInit();
    var databaseFactory = databaseFactoryFfi;

    return await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(version: 1, onCreate: _onCreate),
    );
  }

  // This runs ONLY the first time the database is created
  Future _onCreate(Database db, int version) async {
    print("DBA LOG: Executing CREATE TABLE cleaning_items...");

    await db.execute('''
      CREATE TABLE cleaning_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        parent_id INTEGER,
        name TEXT NOT NULL,
        level TEXT CHECK(level IN ('Building', 'Floor', 'Room', 'Object', 'Task')),
        setup_time_mins INTEGER DEFAULT 0,
        clean_time_mins INTEGER DEFAULT 0,
        frequency_days INTEGER DEFAULT 7,
        last_cleaned TEXT, 
        is_template INTEGER DEFAULT 0,
        FOREIGN KEY (parent_id) REFERENCES cleaning_items (id) ON DELETE CASCADE
      )
    ''');
    Future<void> seedDatabase(Database db) async {
  print("DBA LOG: Seeding initial templates...");

  // 1. Insert the Master Bathroom (The Room)
  int bathId = await db.insert('cleaning_items', {
    'name': 'Master Bath',
    'level': 'Room',
    'is_template': 1,
    'frequency_days': 7,
  });

  // 2. Insert Objects into the Master Bath
  await db.insert('cleaning_items', {
    'parent_id': bathId,
    'name': 'Toilet',
    'level': 'Object',
    'clean_time_mins': 5,
    'is_template': 1,
  });

  await db.insert('cleaning_items', {
    'parent_id': bathId,
    'name': 'Shower/Tub',
    'level': 'Object',
    'clean_time_mins': 15,
    'is_template': 1,
  });

  // 3. Insert the Kitchen (The Room)
  int kitchenId = await db.insert('cleaning_items', {
    'name': 'Kitchen',
    'level': 'Room',
    'is_template': 1,
    'frequency_days': 3,
  });

  // 4. Insert an Object into the Kitchen
  await db.insert('cleaning_items', {
    'parent_id': kitchenId,
    'name': 'Stove Top',
    'level': 'Object',
    'clean_time_mins': 10,
    'is_template': 1,
  });

  print("DBA LOG: Seeding complete.");
}
await seedDatabase(db); // Add this line at the end of _onCreate
    print("DBA LOG: Table created successfully.");
  }
}
