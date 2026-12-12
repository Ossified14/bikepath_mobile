import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bikepath_mobile/main.dart';

void main() {
  testWidgets('Menampilkan layar login saat belum ada sesi', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const BikePathApp());
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke BikePath'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar sekarang'), findsOneWidget);
  });

  testWidgets('Role user melihat tab Rute dan kartu Rute Sepeda', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'access_token': 'dummy-token',
      'user': jsonEncode({
        'id': 1,
        'name': 'Budi',
        'email': 'budi@example.com',
        'role': 'user',
      }),
    });

    await tester.pumpWidget(const BikePathApp());
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang, Budi'), findsOneWidget);
    expect(find.text('Rute Sepeda'), findsOneWidget);
    expect(find.text('Rute'), findsOneWidget);
    expect(find.text('Laporan'), findsOneWidget);
  });

  testWidgets('Role admin tidak melihat menu Rute', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'access_token': 'dummy-token',
      'user': jsonEncode({
        'id': 2,
        'name': 'Admin',
        'email': 'admin@example.com',
        'role': 'admin',
      }),
    });

    await tester.pumpWidget(const BikePathApp());
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang, Admin'), findsOneWidget);
    expect(find.text('Rute Sepeda'), findsNothing);
    expect(find.text('Verifikasi'), findsOneWidget);
  });
}
