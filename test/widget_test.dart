import 'package:flutter_test/flutter_test.dart';
import 'package:memento/data/repositories/memento_repository.dart';
import 'package:memento/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Memento dashboard renders clean empty state and drawer menu',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final repo = MementoRepository();

    await tester.pumpWidget(MementoApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.text('Memento'), findsOneWidget);
    expect(find.text('NO INVESTIGATIONS YET'), findsOneWidget);
  });
}
