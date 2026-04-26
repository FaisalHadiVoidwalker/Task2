import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:task2/main.dart';

void main() {
  testWidgets('menampilkan login saat belum ada token', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(const AppRoot());
    await tester.pump();

    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });
}
