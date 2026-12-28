import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'game.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.game,
    required this.onChanged,
    required this.onExpired,
    required this.onNewGame,
  });

  final Game game;
  final VoidCallback onChanged;
  final VoidCallback onExpired;
  final VoidCallback onNewGame;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final _input = TextEditingController();
  late final _letters = widget.game.found.keys.toList()..sort();
  late final _rowKeys = {for (final l in _letters) l: GlobalKey()};
  late final Timer _clock;
  String? _message;
  bool _isError = false;

  Game get _game => widget.game;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!_checkExpired()) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    _input.dispose();
    super.dispose();
  }

  bool _checkExpired() {
    final over = _game.isOver(DateTime.now());
    if (over) widget.onExpired();
    return over;
  }

  void _submit() {
    final word = _input.text.trim().toLowerCase();
    if (word.isEmpty || _checkExpired()) return;
    final guess = _game.guess(word, DateTime.now());
    _input.clear();
    setState(() {
      _isError = guess == Guess.wrong;
      _message = switch (guess) {
        Guess.correct => '“$word” added',
        Guess.repeated => 'You already have “$word”',
        Guess.wrong => '“$word” isn’t in the list',
      };
    });
    if (guess != Guess.repeated) widget.onChanged();
    if (guess == Guess.correct) {
      HapticFeedback.lightImpact();
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(word[0]));
    }
  }

  /// Scrolls so that the end of the letter's row, the newest word, is visible.
  void _reveal(String letter) {
    final row = _rowKeys[letter]!.currentContext;
    if (row == null) return;
    Scrollable.ensureVisible(
      row,
      alignment: 1,
      duration: const Duration(milliseconds: 250),
    );
  }

  Future<void> _confirmNewGame() async {
    if (_game.count > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Start a new game?'),
          content: const Text('Your current words will be lost.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('New game'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    widget.onNewGame();
  }

  String get _stats {
    final percent = (_game.count / _game.total * 100).toStringAsFixed(2);
    final minutes = _game.endsAt.difference(DateTime.now()).inMinutes;
    final left = minutes < 60 ? '<1' : '${(minutes / 60).round()}';
    return '$percent% · ${_game.wrong} incorrect · $left h left';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('${_game.count} / ${_game.total} words'),
        actions: [
          IconButton(
            tooltip: 'New game',
            icon: const Icon(Icons.refresh),
            onPressed: _confirmNewGame,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            LinearProgressIndicator(value: _game.count / _game.total),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(_stats, style: theme.textTheme.bodySmall),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final letter in _letters)
                      ListTile(
                        key: _rowKeys[letter],
                        leading: Text(
                          letter.toUpperCase(),
                          style: theme.textTheme.titleMedium,
                        ),
                        title: Text(_game.found[letter]!.join('  ')),
                        trailing: Text(
                          '${_game.found[letter]!.length}/${_game.totalFor(letter)}',
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _input,
                autofocus: true,
                // Keyboard suggestions would give words away.
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                // Overrides the default, which closes the keyboard.
                onEditingComplete: _submit,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  hintText: 'Type a word',
                  helperText: _isError ? null : _message ?? '',
                  errorText: _isError ? _message : null,
                  suffixIcon: IconButton(
                    tooltip: 'Enter',
                    icon: const Icon(Icons.send),
                    onPressed: _submit,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
