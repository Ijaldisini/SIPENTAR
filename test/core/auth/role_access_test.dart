import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/core/auth/role_access.dart';

void main() {
  group('RoleAccess.canViewFinance', () {
    test('Pemilik boleh melihat fitur keuangan', () {
      expect(RoleAccess.canViewFinance('pemilik'), isTrue);
    });

    test('Pegawai tidak boleh melihat fitur keuangan', () {
      expect(RoleAccess.canViewFinance('pegawai'), isFalse);
    });

    test('Role dinormalisasi dengan trim dan lowercase', () {
      expect(RoleAccess.canViewFinance('  PEMILIK  '), isTrue);
    });

    test('Role kosong, null, atau tidak dikenal ditolak', () {
      expect(RoleAccess.canViewFinance(null), isFalse);
      expect(RoleAccess.canViewFinance(''), isFalse);
      expect(RoleAccess.canViewFinance('admin'), isFalse);
    });
  });
}
