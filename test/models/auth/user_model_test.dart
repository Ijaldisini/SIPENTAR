import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/models/auth/user_model.dart';

void main() {
  group('UserModel', () {
    final baseJson = <String, dynamic>{
      'id': 12,
      'nama': 'Budi Santoso',
      'username': 'budi_santoso',
      'role': 'pegawai',
    };

    test('parses an active employee from API JSON', () {
      final user = UserModel.fromJson({...baseJson, 'is_active': true});

      expect(user.id, 12);
      expect(user.nama, 'Budi Santoso');
      expect(user.username, 'budi_santoso');
      expect(user.role, 'pegawai');
      expect(user.isActive, isTrue);
    });

    test('parses an inactive employee from API JSON', () {
      final user = UserModel.fromJson({...baseJson, 'is_active': false});

      expect(user.isActive, isFalse);
    });

    test('defaults to active when legacy JSON omits is_active', () {
      final user = UserModel.fromJson(baseJson);

      expect(user.isActive, isTrue);
    });

    test('rejects is_active when its type is not boolean', () {
      expect(
        () => UserModel.fromJson({...baseJson, 'is_active': 'false'}),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects invalid user id', () {
      expect(
        () => UserModel.fromJson({...baseJson, 'id': 'invalid'}),
        throwsA(isA<FormatException>()),
      );
    });

    test('keeps constructor compatibility and defaults to active', () {
      const user = UserModel(
        id: 7,
        nama: 'Siti Rahayu',
        username: 'siti',
        role: 'pegawai',
      );

      expect(user.isActive, isTrue);
    });

    test('constructor can represent an inactive user', () {
      const user = UserModel(
        id: 8,
        nama: 'Andi',
        username: 'andi',
        role: 'pegawai',
        isActive: false,
      );

      expect(user.isActive, isFalse);
    });
  });
}
