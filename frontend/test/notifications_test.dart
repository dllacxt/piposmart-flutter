import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:piposmart/api.dart';
import 'package:piposmart/main.dart';

class FakeNotificationApi extends Api {
  final Json result;
  Map<String, String>? lastQuery;
  FakeNotificationApi(this.result);

  @override
  Future<Json> call(
    String path, {
    String method = 'GET',
    Json? body,
    Map<String, String>? query,
  }) async {
    lastQuery = query;
    return result;
  }
}

Widget testApp(Widget child) => MaterialApp(
  locale: const Locale('id', 'ID'),
  supportedLocales: const [Locale('id', 'ID')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: child,
);

void main() {
  testWidgets('Notifikasi kosong memakai filter pesanan terlambat', (
    tester,
  ) async {
    final api = FakeNotificationApi({
      'items': <Json>[],
      'total': 0,
      'pages': 0,
    });
    await tester.pumpWidget(testApp(NotificationsPage(api, (_) async {})));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada notifikasi'), findsOneWidget);
    expect(api.lastQuery?['filter'], 'late');
    expect(api.lastQuery?['sort'], 'due');
  });

  testWidgets('Notifikasi membuka detail pesanan yang dipilih', (tester) async {
    final api = FakeNotificationApi({
      'items': <Json>[
        {
          'id': 12,
          'customer': 'Contoh',
          'status': 'Diterima',
          'due': 1893456000,
        },
      ],
      'total': 1,
      'pages': 1,
    });
    int? opened;
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => NotificationsPage(api, (id) async {
                  opened = id;
                }),
              ),
            ),
            child: const Text('Buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    expect(find.text('TR/00012 • Contoh'), findsOneWidget);
    await tester.tap(find.text('Pesanan terlambat'));
    await tester.pumpAndSettle();
    expect(opened, 12);
  });
}
