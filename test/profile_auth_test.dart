import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:sibekas_mobile/core/api_client.dart';
import 'package:sibekas_mobile/features/auth/register_screen.dart';
import 'package:sibekas_mobile/features/profile/edit_profile_screen.dart';
import 'package:sibekas_mobile/models/models.dart';

http.Response _json(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void _bigScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  group('ApiClient.register', () {
    test('mengirim payload benar dan memulai sesi', () async {
      http.Request? registerRequest;
      final api = ApiClient(
        baseUrl: 'http://test/api/v1/',
        client: MockClient((request) async {
          if (request.url.path.endsWith('auth/register/')) {
            registerRequest = request;
            return _json({
              'token': 'abc',
              'profile': {'username': 'miyuki'},
            }, 201);
          }
          // Request lain yang dipicu setelah login (mis. keranjang).
          if (request.url.path.endsWith('cart/')) {
            return _json({'items': [], 'subtotal': 0, 'total_items': 0}, 200);
          }
          return _json({'detail': 'tidak diharapkan'}, 404);
        }),
      );

      await api.register(
        username: ' miyuki ',
        email: 'miyuki@ui.ac.id',
        password: 'KataSandiKuat123!',
        confirmPassword: 'KataSandiKuat123!',
      );

      expect(registerRequest, isNotNull);
      expect(registerRequest!.url.path, '/api/v1/auth/register/');
      final body = jsonDecode(registerRequest!.body) as Map<String, dynamic>;
      expect(body['username'], 'miyuki');
      expect(body['password1'], 'KataSandiKuat123!');
      expect(body['password2'], 'KataSandiKuat123!');
      expect(api.isLoggedIn, isTrue);
      expect(api.username, 'miyuki');
    });

    test('menampilkan pesan galat validasi per field', () async {
      final api = ApiClient(
        baseUrl: 'http://test/api/v1/',
        client: MockClient(
          (_) async => _json({
            'email': ['Gunakan email dengan domain @ui.ac.id.'],
          }, 400),
        ),
      );

      expect(
        () => api.register(
          username: 'a',
          email: 'a@gmail.com',
          password: 'x',
          confirmPassword: 'x',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Gunakan email dengan domain @ui.ac.id.',
          ),
        ),
      );
      expect(api.isLoggedIn, isFalse);
    });
  });

  group('RegisterScreen', () {
    testWidgets('menolak input tidak valid tanpa memanggil server', (
      tester,
    ) async {
      _bigScreen(tester);
      var calls = 0;
      final api = ApiClient(
        baseUrl: 'http://test/api/v1/',
        client: MockClient((_) async {
          calls++;
          return _json({}, 500);
        }),
      );
      await tester.pumpWidget(MaterialApp(home: RegisterScreen(api: api)));

      await tester.enterText(_field('Email UI'), 'a@gmail.com');
      await tester.enterText(_field('Kata sandi'), 'abc12345');
      await tester.enterText(_field('Konfirmasi kata sandi'), 'beda');
      await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
      await tester.pump();

      expect(find.text('Isi username.'), findsOneWidget);
      expect(
        find.text('Gunakan email dengan domain @ui.ac.id.'),
        findsOneWidget,
      );
      expect(find.text('Konfirmasi kata sandi tidak cocok.'), findsOneWidget);
      expect(calls, 0);
    });
  });

  group('EditProfileScreen', () {
    const empty = ProfileData(
      username: 'tes',
      email: 'tes@ui.ac.id',
      fullName: '',
      faculty: '',
      studentId: '',
      phone: '',
      bio: '',
      address: '',
      isStaff: false,
    );

    testWidgets('memvalidasi NPM dan telepon seperti ProfileForm', (
      tester,
    ) async {
      _bigScreen(tester);
      final api = ApiClient(
        baseUrl: 'http://test/api/v1/',
        client: MockClient((_) async => _json({}, 500)),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: EditProfileScreen(api: api, profile: empty),
        ),
      );

      await tester.enterText(_field('Nama Lengkap'), 'Rachelin');
      await tester.enterText(_field('Fakultas'), 'Fasilkom');
      await tester.enterText(_field('NPM'), '123456789');
      await tester.enterText(_field('Nomor Telepon'), '08ab');
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pump();

      expect(find.text('NPM harus memiliki tepat 10 digit.'), findsOneWidget);
      expect(
        find.text('Hanya boleh berisi angka, +, - atau spasi.'),
        findsOneWidget,
      );
      expect(find.text('Alamat tidak boleh kosong.'), findsOneWidget);
    });
  });
}
