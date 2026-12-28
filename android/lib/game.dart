import 'dart:convert';

/// Words grouped by first letter, most frequent first.
typedef WordList = Map<String, List<String>>;

WordList parseWords(String text) {
  final words = <String, List<String>>{};
  for (final word in const LineSplitter().convert(text)) {
    if (word.isNotEmpty) (words[word[0]] ??= []).add(word);
  }
  return words;
}

/// The value is the share (%) of each letter's words that is in play:
/// the higher it is, the rarer the words.
enum Difficulty {
  easy('Easy', 20),
  medium('Medium', 50),
  hard('Hard', 100);

  const Difficulty(this.label, this.percent);
  final String label;
  final int percent;
}

enum Guess { correct, repeated, wrong }

class Game {
  Game._(
    WordList words,
    this.difficulty,
    this.endsAt,
    this.wrong,
    Map<String, List<String>> found,
  ) : _valid = {
        for (final MapEntry(:key, :value) in words.entries)
          key: value
              .take((value.length * difficulty.percent / 100).round())
              .toSet(),
      },
      found = {for (final letter in words.keys) letter: found[letter] ?? []};

  Game.start(WordList words, Difficulty difficulty, DateTime now)
    : this._(words, difficulty, now.add(timeLimit), 0, {});

  factory Game.fromJson(WordList words, String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    return Game._(
      words,
      Difficulty.values.byName(json['difficulty'] as String),
      DateTime.fromMillisecondsSinceEpoch(json['endsAt'] as int),
      json['wrong'] as int,
      (json['found'] as Map<String, dynamic>).map(
        (letter, list) => MapEntry(letter, List<String>.from(list as List)),
      ),
    );
  }

  /// A game ends after this long without a new word.
  static const timeLimit = Duration(hours: 24);

  final Difficulty difficulty;
  final Map<String, List<String>> found;
  final Map<String, Set<String>> _valid;
  DateTime endsAt;
  int wrong;

  late final int total = _valid.values.fold(0, (sum, w) => sum + w.length);
  int get count => found.values.fold(0, (sum, w) => sum + w.length);
  int totalFor(String letter) => _valid[letter]!.length;
  bool isOver(DateTime now) => !now.isBefore(endsAt);

  /// [word] must be trimmed, lower case and not empty.
  Guess guess(String word, DateTime now) {
    final letter = word[0];
    if (found[letter]?.contains(word) ?? false) return Guess.repeated;
    if (!(_valid[letter]?.contains(word) ?? false)) {
      wrong++;
      return Guess.wrong;
    }
    found[letter]!.add(word);
    endsAt = now.add(timeLimit);
    return Guess.correct;
  }

  String toJson() => jsonEncode({
    'difficulty': difficulty.name,
    'endsAt': endsAt.millisecondsSinceEpoch,
    'wrong': wrong,
    'found': found,
  });
}
