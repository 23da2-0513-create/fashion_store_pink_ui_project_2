import 'package:flutter_test/flutter_test.dart';
import 'package:fashion_store_pink_ui/main.dart';

void main() {
  testWidgets('app loads', (tester) async {
    await tester.pumpWidget(const FashionStoreApp());
    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
