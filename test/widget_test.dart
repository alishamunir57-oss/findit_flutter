import 'package:flutter_test/flutter_test.dart';
import 'package:findit/models/user_model.dart';

void main() {
  test('UserModel parses public users fields', () {
    final user = UserModel.fromJson({
      'id': 'user-id',
      'full_name': 'Student Name',
      'email': 'student@example.com',
      'phone': '0123456789',
      'role': 'student',
      'created_at': '2026-01-01T10:00:00Z',
    });

    expect(user.fullName, 'Student Name');
    expect(user.phone, '0123456789');
    expect(user.role, 'student');
  });
}
