import 'package:flutter_test/flutter_test.dart';
import 'package:piposmart/main.dart';

void main() {
  test('Kode nota menerima angka atau format QR', () {
    expect(parseOrder('TR/00021'), 21);
    expect(parseOrder('4'), 4);
    expect(parseOrder('TR/00000'), isNull);
    expect(parseOrder('https://invalid.test'), isNull);
  });
  testWidgets('Login memvalidasi email dan kata sandi tanpa akses server', (
    tester,
  ) async {
    await tester.pumpWidget(const Piposmart());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan alamat email yang valid.'), findsOneWidget);
    expect(find.text('Gunakan minimal 8 karakter.'), findsOneWidget);
  });
}
