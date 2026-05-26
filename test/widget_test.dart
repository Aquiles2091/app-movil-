import 'package:albaran_paquetes/services/password_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PasswordService verifica hash', () {
    final hash = PasswordService.hash('1234');
    expect(PasswordService.verificar('1234', hash), isTrue);
    expect(PasswordService.verificar('wrong', hash), isFalse);
  });
}
