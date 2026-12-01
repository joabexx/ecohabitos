import 'package:ecohabitos/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Persiste título e situação dos hábitos', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = HabitStorage();
    expect(await storage.load(), isEmpty);
    await storage.save([const Habit('Economizar água', done: true)]);
    final restored = await HabitStorage().load();
    expect(restored.single.title, 'Economizar água');
    expect(restored.single.done, isTrue);
    await storage.save([]);
    expect(await storage.load(), isEmpty);
  });
  testWidgets('Adiciona, conclui, navega e remove', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const EcoHabitosApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Novo hábito'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Separar papel');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    expect(find.text('Separar papel'), findsOneWidget);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(find.text('Concluído'), findsOneWidget);
    await tester.tap(find.byTooltip('Meu progresso'));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Excluir hábito'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remover'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum hábito cadastrado'), findsOneWidget);
  });
}
