import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game.dart';
import 'game_screen.dart';
import 'start_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final words = parseWords(await rootBundle.loadString('assets/words.txt'));
  runApp(WordsApp(words: words, prefs: await SharedPreferences.getInstance()));
}

class WordsApp extends StatefulWidget {
  const WordsApp({super.key, required this.words, required this.prefs});

  final WordList words;
  final SharedPreferences prefs;

  @override
  State<WordsApp> createState() => _WordsAppState();
}

class _WordsAppState extends State<WordsApp> {
  static const _key = 'game';
  Game? _game;

  @override
  void initState() {
    super.initState();
    final saved = widget.prefs.getString(_key);
    if (saved != null) _game = Game.fromJson(widget.words, saved);
  }

  void _start(Difficulty difficulty) {
    setState(() {
      _game = Game.start(widget.words, difficulty, DateTime.now());
    });
    _save();
  }

  void _save() => widget.prefs.setString(_key, _game!.toJson());

  void _discard() {
    setState(() => _game = null);
    widget.prefs.remove(_key);
  }

  ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: brightness,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return MaterialApp(
      title: 'Words',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: game == null || game.isOver(DateTime.now())
          ? StartScreen(finished: game, onStart: _start)
          : GameScreen(
              game: game,
              onChanged: _save,
              onExpired: () => setState(() {}),
              onNewGame: _discard,
            ),
    );
  }
}
