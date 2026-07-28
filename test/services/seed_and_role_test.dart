// import 'package:flutter_test/flutter_test.dart';
// import 'package:sqflite/sqflite.dart' show Sqflite, inMemoryDatabasePath;
// import 'package:sqflite_common_ffi/sqflite_ffi.dart';
// import 'package:sunfound/models/app_user.dart';
// import 'package:sunfound/services/auth_service.dart';
// import 'package:sunfound/services/database_helper.dart';
// import 'package:sunfound/services/report_image_service.dart';

// /// Verifies the first-run seed: demo accounts exist, the admin account has
// /// the admin role, and sample reports are created.
// void main() {
//   const auth = AuthService();

//   setUpAll(() async {
//     sqfliteFfiInit();
//     databaseFactory = databaseFactoryFfi;
//     DatabaseHelper.seedOnFirstRun = true; // exercise the seeder
//     DatabaseHelper.testDatabasePath = inMemoryDatabasePath;
//     await DatabaseHelper.instance.close();
//   });

//   tearDownAll(() => DatabaseHelper.instance.close());

//   test('seeds a student demo account that can log in', () async {
//     final user = await auth.login('student@sunway.edu.my', 'student123');
//     expect(user, isNotNull);
//     expect(user!.role, UserRole.student);
//     expect(user.isAdmin, isFalse);
//   });

//   test('seeds an admin demo account with the admin role', () async {
//     final admin = await auth.login('admin@sunway.edu.my', 'admin123');
//     expect(admin, isNotNull);
//     expect(admin!.role, UserRole.admin);
//     expect(admin.isAdmin, isTrue);
//   });

//   test('seeds sample reports', () async {
//     final db = await DatabaseHelper.instance.database;
//     final count = Sqflite.firstIntValue(
//       await db.rawQuery('SELECT COUNT(*) FROM reports'),
//     );
//     expect(count, greaterThanOrEqualTo(6));
//   });

//   test('seeded reports use bundled asset images', () async {
//     final db = await DatabaseHelper.instance.database;
//     final rows = await db.query('reports', columns: ['imagePath']);
//     expect(
//       rows.every(
//         (r) => (r['imagePath'] as String?)?.startsWith('asset:') ?? false,
//       ),
//       isTrue,
//     );
//   });

//   test('one seeded report has a multi-photo gallery', () async {
//     final db = await DatabaseHelper.instance.database;
//     final rows = await db.query('reports', where: "title = 'AirPods Pro'");
//     final reportId = rows.first['id'] as int;
//     final gallery = await const ReportImageService().galleryFor(
//       reportId,
//       rows.first['imagePath'] as String?,
//     );
//     // Cover photo plus the two seeded extras.
//     expect(gallery, hasLength(3));
//     expect(gallery.first, contains('airpods'));
//   });

//   test(
//     'seeded reports carry a lifecycle, and one is already returned',
//     () async {
//       final db = await DatabaseHelper.instance.database;
//       final returned = Sqflite.firstIntValue(
//         await db.rawQuery(
//           "SELECT COUNT(*) FROM reports WHERE lifecycle = 'returned'",
//         ),
//       );
//       expect(returned, greaterThanOrEqualTo(1));
//     },
//   );
// }
