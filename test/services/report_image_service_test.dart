// import 'package:flutter_test/flutter_test.dart';
// import 'package:sqflite_common_ffi/sqflite_ffi.dart';
// import 'package:sunfound/models/item_report.dart';
// import 'package:sunfound/services/auth_service.dart';
// import 'package:sunfound/services/database_helper.dart';
// import 'package:sunfound/services/report_image_service.dart';
// import 'package:sunfound/services/report_service.dart';

// /// Covers the multi-image gallery: extra photos are stored in order, the
// /// cover photo leads the gallery, and the five-image cap is enforced.
// void main() {
//   const auth = AuthService();
//   const reports = ReportService();
//   const images = ReportImageService();

//   setUpAll(() {
//     sqfliteFfiInit();
//     databaseFactory = databaseFactoryFfi;
//     DatabaseHelper.seedOnFirstRun = false;
//     DatabaseHelper.testDatabasePath = inMemoryDatabasePath;
//   });

//   setUp(() => DatabaseHelper.instance.close());

//   tearDownAll(() => DatabaseHelper.instance.close());

//   Future<ItemReport> makeReport() async {
//     await auth.register(
//       fullName: 'Image Tester',
//       studentId: '21011111',
//       email: 'img@sunway.edu.my',
//       password: 'secret123',
//     );
//     final user = await auth.login('img@sunway.edu.my', 'secret123');
//     final now = DateTime.now();
//     return reports.insert(
//       ItemReport(
//         userId: user!.id!,
//         title: 'Backpack',
//         description: 'Grey backpack with a laptop sleeve',
//         category: 'Bags',
//         status: ReportStatus.found,
//         itemDate: now,
//         location: 'Library',
//         imagePath: 'cover.png',
//         createdAt: now,
//         updatedAt: now,
//       ),
//     );
//   }

//   test('extra images are stored and returned in order', () async {
//     final report = await makeReport();
//     await images.replaceAll(report.id!, ['b.png', 'c.png']);
//     expect(await images.pathsFor(report.id!), ['b.png', 'c.png']);
//   });

//   test('gallery puts the cover photo first', () async {
//     final report = await makeReport();
//     await images.replaceAll(report.id!, ['b.png', 'c.png']);
//     final gallery = await images.galleryFor(report.id!, report.imagePath);
//     expect(gallery, ['cover.png', 'b.png', 'c.png']);
//   });

//   test('replaceAll caps the extras at four (five photos in total)', () async {
//     final report = await makeReport();
//     await images.replaceAll(report.id!, [
//       'a.png',
//       'b.png',
//       'c.png',
//       'd.png',
//       'e.png',
//       'f.png',
//     ]);
//     expect(await images.pathsFor(report.id!), hasLength(4));
//   });

//   test('deleting a report cascades to its images', () async {
//     final report = await makeReport();
//     await images.replaceAll(report.id!, ['b.png']);
//     await reports.delete(report.id!, report.userId);
//     expect(await images.pathsFor(report.id!), isEmpty);
//   });
// }
