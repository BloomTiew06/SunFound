// import 'package:flutter/foundation.dart' show debugPrint;
// import 'package:path/path.dart';

// import 'package:supabase_flutter/supabase_flutter.dart';

// import 'auth_service.dart' show hashPassword;

// /// Lazily-initialised singleton that owns the single SQLite connection
// /// used by the whole application.
// ///
// /// Schema v2 adds user roles, the report lifecycle, multiple images, claims,
// /// messages, notifications, favourites and abuse reports. Foreign keys are
// /// enabled on every connection so ON DELETE CASCADE works. On first launch
// /// (empty database) a set of demo accounts and sample reports is seeded.
// class DatabaseHelper {
//   DatabaseHelper._();

//   /// The single shared instance.
//   static final DatabaseHelper instance = DatabaseHelper._();

//   static const String _dbName = 'sunfound.db';
//   static const int _dbVersion = 2;

//   /// When false, no demo accounts or sample reports are seeded. Tests set
//   /// this so they run against a clean, predictable database.
//   static bool seedOnFirstRun = true;

//   /// Overrides the database file path (tests set this to an in-memory path
//   /// so they never touch — or contend for — the shared on-disk file).
//   static String? testDatabasePath;

//   static Database? _db;

//   /// Opens the database on first access and caches the connection.
//   Future<Database> get database async => _db ??= await _init();

//   Future<Database> _init() async {
//     final path = testDatabasePath ?? join(await getDatabasesPath(), _dbName);
//     Database db;
//     try {
//       db = await _open(path);
//     } catch (e) {
//       // A local database left over from an incompatible older build (common
//       // in the browser, where it lives in IndexedDB) would otherwise make
//       // the app fail to start. Recreate it from scratch instead.
//       debugPrint('SunFound: could not open database ($e) — recreating it.');
//       await deleteDatabase(path);
//       db = await _open(path);
//     }
//     // Safety net: seed if the database exists but has no users (e.g. an
//     // upgraded empty database, or the web build's first run).
//     if (seedOnFirstRun) await _seedIfEmpty(db);
//     return db;
//   }

//   Future<Database> _open(String path) => openDatabase(
//     path,
//     version: _dbVersion,
//     onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
//     onCreate: (db, v) async {
//       await _createSchema(db);
//       if (seedOnFirstRun) await _seed(db);
//     },
//     onUpgrade: _migrate,
//   );

//   Future<void> _createSchema(Database db) async {
//     await db.execute('''
//       CREATE TABLE users(
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         fullName TEXT NOT NULL,
//         studentId TEXT NOT NULL,
//         email TEXT NOT NULL UNIQUE,
//         passwordHash TEXT NOT NULL,
//         role TEXT NOT NULL DEFAULT 'student',
//         createdAt TEXT NOT NULL
//       )
//     ''');
//     await db.execute('''
//       CREATE TABLE reports(
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         userId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//         title TEXT NOT NULL,
//         description TEXT NOT NULL,
//         category TEXT NOT NULL,
//         status TEXT NOT NULL,
//         lifecycle TEXT NOT NULL DEFAULT 'active',
//         itemDate TEXT NOT NULL,
//         location TEXT NOT NULL,
//         colour TEXT,
//         building TEXT,
//         imagePath TEXT,
//         isResolved INTEGER NOT NULL DEFAULT 0,
//         createdAt TEXT NOT NULL,
//         updatedAt TEXT NOT NULL
//       )
//     ''');
//     await db.execute('''
//       CREATE TABLE claim_questions(
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         reportId INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
//         question TEXT NOT NULL,
//         options TEXT NOT NULL,
//         correctIndex INTEGER NOT NULL
//       )
//     ''');
//     await db.execute('''
//       CREATE TABLE report_images(
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         reportId INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
//         path TEXT NOT NULL,
//         position INTEGER NOT NULL DEFAULT 0
//       )
//     ''');
//     await db.execute('''
//       CREATE TABLE claims(
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         reportId INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
//         claimantId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//         answers TEXT NOT NULL,
//         status TEXT NOT NULL DEFAULT 'pending',
//         note TEXT,
//         createdAt TEXT NOT NULL
//       )
//     ''');
//     await db.execute('''
//       CREATE TABLE messages(
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         reportId INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
//         senderId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//         receiverId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//         body TEXT NOT NULL,
//         createdAt TEXT NOT NULL
//       )
//     ''');
//     await db.execute('''
//       CREATE TABLE notifications(
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         userId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//         type TEXT NOT NULL,
//         body TEXT NOT NULL,
//         reportId INTEGER,
//         isRead INTEGER NOT NULL DEFAULT 0,
//         createdAt TEXT NOT NULL
//       )
//     ''');
//     await db.execute('''
//       CREATE TABLE favourites(
//         userId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//         reportId INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
//         createdAt TEXT NOT NULL,
//         PRIMARY KEY (userId, reportId)
//       )
//     ''');
//     await db.execute('''
//       CREATE TABLE abuse_reports(
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         reportId INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
//         reporterId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//         reason TEXT NOT NULL,
//         resolved INTEGER NOT NULL DEFAULT 0,
//         createdAt TEXT NOT NULL
//       )
//     ''');
//   }

//   /// Upgrades a v1 database in place, preserving existing rows.
//   Future<void> _migrate(Database db, int oldVersion, int newVersion) async {
//     if (oldVersion < 2) {
//       await db.execute(
//         "ALTER TABLE users ADD COLUMN role TEXT NOT NULL DEFAULT 'student'",
//       );
//       await db.execute(
//         "ALTER TABLE reports ADD COLUMN lifecycle TEXT NOT NULL "
//         "DEFAULT 'active'",
//       );
//       await db.execute('ALTER TABLE reports ADD COLUMN colour TEXT');
//       await db.execute('ALTER TABLE reports ADD COLUMN building TEXT');
//       // Carry the old boolean into the new lifecycle.
//       await db.execute(
//         "UPDATE reports SET lifecycle = 'returned' WHERE isResolved = 1",
//       );
//       await db.execute('''
//         CREATE TABLE report_images(
//           id INTEGER PRIMARY KEY AUTOINCREMENT,
//           reportId INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
//           path TEXT NOT NULL,
//           position INTEGER NOT NULL DEFAULT 0
//         )
//       ''');
//       await db.execute('''
//         CREATE TABLE claims(
//           id INTEGER PRIMARY KEY AUTOINCREMENT,
//           reportId INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
//           claimantId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//           answers TEXT NOT NULL,
//           status TEXT NOT NULL DEFAULT 'pending',
//           note TEXT,
//           createdAt TEXT NOT NULL
//         )
//       ''');
//       await db.execute('''
//         CREATE TABLE messages(
//           id INTEGER PRIMARY KEY AUTOINCREMENT,
//           reportId INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
//           senderId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//           receiverId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//           body TEXT NOT NULL,
//           createdAt TEXT NOT NULL
//         )
//       ''');
//       await db.execute('''
//         CREATE TABLE notifications(
//           id INTEGER PRIMARY KEY AUTOINCREMENT,
//           userId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//           type TEXT NOT NULL,
//           body TEXT NOT NULL,
//           reportId INTEGER,
//           isRead INTEGER NOT NULL DEFAULT 0,
//           createdAt TEXT NOT NULL
//         )
//       ''');
//       await db.execute('''
//         CREATE TABLE favourites(
//           userId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//           reportId INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
//           createdAt TEXT NOT NULL,
//           PRIMARY KEY (userId, reportId)
//         )
//       ''');
//       await db.execute('''
//         CREATE TABLE abuse_reports(
//           id INTEGER PRIMARY KEY AUTOINCREMENT,
//           reportId INTEGER NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
//           reporterId INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
//           reason TEXT NOT NULL,
//           resolved INTEGER NOT NULL DEFAULT 0,
//           createdAt TEXT NOT NULL
//         )
//       ''');
//     }
//   }

//   Future<void> _seedIfEmpty(Database db) async {
//     final count = Sqflite.firstIntValue(
//       await db.rawQuery('SELECT COUNT(*) FROM users'),
//     );
//     if (count == 0) await _seed(db);
//   }

//   /// Inserts demo accounts and sample reports for first-run demonstration.
//   Future<void> _seed(Database db) async {
//     final now = DateTime.now();
//     String iso(int daysAgo) =>
//         now.subtract(Duration(days: daysAgo)).toIso8601String();

//     final alex = await db.insert('users', {
//       'fullName': 'Alex Tan',
//       'studentId': '21012345',
//       'email': 'student@sunway.edu.my',
//       'passwordHash': hashPassword('student123'),
//       'role': 'student',
//       'createdAt': iso(120),
//     });
//     final taylor = await db.insert('users', {
//       'fullName': 'Taylor Lim',
//       'studentId': '21067890',
//       'email': 'taylor@sunway.edu.my',
//       'passwordHash': hashPassword('student123'),
//       'role': 'student',
//       'createdAt': iso(90),
//     });
//     await db.insert('users', {
//       'fullName': 'Security Office',
//       'studentId': 'ADMIN01',
//       'email': 'admin@sunway.edu.my',
//       'passwordHash': hashPassword('admin123'),
//       'role': 'admin',
//       'createdAt': iso(200),
//     });

//     Future<void> report(
//       Map<String, Object?> data, {
//       List<String> extraImages = const [],
//     }) async {
//       final id = await db.insert('reports', data);
//       var pos = 0;
//       for (final path in extraImages) {
//         await db.insert('report_images', {
//           'reportId': id,
//           'path': path,
//           'position': pos++,
//         });
//       }
//     }

//     Map<String, Object?> base({
//       required int userId,
//       required String title,
//       required String description,
//       required String category,
//       required String status,
//       required String location,
//       required String building,
//       required String colour,
//       required String image,
//       String lifecycle = 'active',
//       required int daysAgo,
//     }) => {
//       'userId': userId,
//       'title': title,
//       'description': description,
//       'category': category,
//       'status': status,
//       'lifecycle': lifecycle,
//       'itemDate': iso(daysAgo),
//       'location': location,
//       'building': building,
//       'colour': colour,
//       'imagePath': image,
//       'isResolved': (lifecycle == 'returned' || lifecycle == 'closed') ? 1 : 0,
//       'createdAt': iso(daysAgo),
//       'updatedAt': iso(daysAgo),
//     };

//     // This one carries extra gallery photos so the multi-image viewer
//     // can be demonstrated straight after install.
//     await report(
//       base(
//         userId: taylor,
//         title: 'AirPods Pro',
//         description:
//             'White Apple AirPods (2nd Generation) in a charging case. '
//             'Clean condition, found near the library entrance.',
//         category: 'Electronics',
//         status: 'found',
//         location: 'Library',
//         building: 'Library',
//         colour: 'White',
//         image: 'asset:assets/samples/airpods.png',
//         daysAgo: 2,
//       ),
//       extraImages: const [
//         'asset:assets/samples/card.png',
//         'asset:assets/samples/laptop.png',
//       ],
//     );
//     await report(
//       base(
//         userId: alex,
//         title: 'Brown Leather Wallet',
//         description:
//             'Small brown leather wallet with a few cards inside. '
//             'Lost somewhere around the cafeteria at lunch.',
//         category: 'Wallet',
//         status: 'lost',
//         location: 'Cafeteria',
//         building: 'University Building',
//         colour: 'Brown',
//         image: 'asset:assets/samples/wallet.png',
//         daysAgo: 1,
//       ),
//     );
//     await report(
//       base(
//         userId: taylor,
//         title: 'Blue Kaco Water Bottle',
//         description:
//             'Blue insulated Kaco water bottle with a few stickers on it. '
//             'Left at a Level 2 study pod.',
//         category: 'Water Bottle',
//         status: 'found',
//         location: 'Library',
//         building: 'Library',
//         colour: 'Blue',
//         image: 'asset:assets/samples/bottle.png',
//         daysAgo: 3,
//       ),
//     );
//     await report(
//       base(
//         userId: alex,
//         title: 'Car Keys with Lanyard',
//         description:
//             'A set of car keys on a red Sunway lanyard. Dropped near the '
//             'parking area B.',
//         category: 'Keys',
//         status: 'lost',
//         location: 'Parking',
//         building: 'Parking',
//         colour: 'Red',
//         image: 'asset:assets/samples/keys.png',
//         daysAgo: 4,
//       ),
//     );
//     await report(
//       base(
//         userId: taylor,
//         title: 'Student ID Card',
//         description:
//             'Found a Sunway student ID card near the atrium turnstiles. '
//             'Handed a photo to security.',
//         category: 'Student Card',
//         status: 'found',
//         location: 'Atrium',
//         building: 'University Building',
//         colour: 'Multicolour',
//         image: 'asset:assets/samples/card.png',
//         daysAgo: 5,
//       ),
//     );
//     await report(
//       base(
//         userId: alex,
//         title: 'Silver ASUS Laptop',
//         description:
//             'Silver ASUS ZenBook in a grey sleeve. Left in a classroom '
//             'block seminar room after class.',
//         category: 'Electronics',
//         status: 'lost',
//         location: 'Classroom Block',
//         building: 'Classroom Block',
//         colour: 'Grey',
//         image: 'asset:assets/samples/laptop.png',
//         daysAgo: 6,
//       ),
//     );
//     await report(
//       base(
//         userId: taylor,
//         title: 'Black Umbrella',
//         description:
//             'Plain black foldable umbrella found at the sports complex '
//             'entrance during the rain.',
//         category: 'Other',
//         status: 'found',
//         location: 'Sports Complex',
//         building: 'Sports Complex',
//         colour: 'Black',
//         image: 'asset:assets/samples/umbrella.png',
//         daysAgo: 7,
//       ),
//     );
//     await report(
//       base(
//         userId: alex,
//         title: 'Grey Backpack (returned)',
//         description:
//             'Grey Herschel backpack recovered and returned to its owner. '
//             'Kept here as an example of a completed report.',
//         category: 'Bags',
//         status: 'found',
//         location: 'Residence Hall',
//         building: 'Residence Hall',
//         colour: 'Grey',
//         image: 'asset:assets/samples/backpack.png',
//         lifecycle: 'returned',
//         daysAgo: 20,
//       ),
//     );
//   }

//   /// Closes and forgets the cached connection (used by tests).
//   Future<void> close() async {
//     await _db?.close();
//     _db = null;
//   }
// }
