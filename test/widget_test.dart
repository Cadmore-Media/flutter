import 'package:cadmore_player_test/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('asks for a full https URL', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Paste a Player URL and tap Load.'), findsOneWidget);

    await tester.tap(find.text('Load'));
    await tester.pump();

    expect(find.text('Enter a full https:// Player URL.'), findsOneWidget);
  });
}
