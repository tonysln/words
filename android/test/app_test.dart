import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:words/game.dart';
import 'package:words/main.dart';

void main() {
  final words = parseWords('at\nan\nbe\nby\n');

  Future<SharedPreferences> launch(WidgetTester tester, [Game? saved]) async {
    SharedPreferences.setMockInitialValues({
      if (saved != null) 'game': saved.toJson(),
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(WordsApp(words: words, prefs: prefs));
    return prefs;
  }

  Future<void> enter(WidgetTester tester, String word) async {
    await tester.enterText(find.byType(TextField), word);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  testWidgets('play, get feedback, save, start over', (tester) async {
    final prefs = await launch(tester);
    await tester.tap(find.text('Hard'));
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 4 words'), findsOneWidget);

    await enter(tester, ' At ');
    expect(find.text('1 / 4 words'), findsOneWidget);
    expect(find.text('“at” added'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isTrue);

    await enter(tester, 'at');
    expect(find.text('You already have “at”'), findsOneWidget);
    await enter(tester, 'xyz');
    expect(find.text('“xyz” isn’t in the list'), findsOneWidget);
    expect(find.textContaining('1 incorrect'), findsOneWidget);
    expect(Game.fromJson(words, prefs.getString('game')!).count, 1);

    await tester.tap(find.byTooltip('New game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 4 words'), findsOneWidget);

    await tester.tap(find.byTooltip('New game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();
    expect(find.text('Play'), findsOneWidget);
    expect(prefs.getString('game'), isNull);
  });

  testWidgets('resumes a saved game', (tester) async {
    final now = DateTime.now();
    final game = Game.start(words, Difficulty.hard, now)..guess('by', now);
    await launch(tester, game);
    expect(find.text('1 / 4 words'), findsOneWidget);
    expect(find.text('by'), findsOneWidget);
  });

  testWidgets('shows the result of an expired game', (tester) async {
    final past = DateTime.now().subtract(const Duration(hours: 25));
    final game = Game.start(words, Difficulty.hard, past)..guess('by', past);
    await launch(tester, game);
    expect(find.text('Time’s up! Words named: 1'), findsOneWidget);
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 4 words'), findsOneWidget);
  });
}
