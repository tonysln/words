import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:words/game.dart';

void main() {
  final now = DateTime(2026);
  final words = parseWords('at\nan\nand\nant\nape\nbe\nby\n');

  test('difficulty limits each letter to its most frequent words', () {
    final game = Game.start(words, Difficulty.medium, now);
    expect(game.totalFor('a'), 3);
    expect(game.total, 4);
    expect(game.guess('and', now), Guess.correct);
    expect(game.guess('ape', now), Guess.wrong);
  });

  test('counts new and wrong words, ignores repeats', () {
    final game = Game.start(words, Difficulty.hard, now);
    expect(game.guess('at', now), Guess.correct);
    expect(game.guess('at', now), Guess.repeated);
    expect(game.guess('zzz', now), Guess.wrong);
    expect(game.guess('é1', now), Guess.wrong);
    expect((game.count, game.wrong), (1, 2));
  });

  test('only a new word extends the 24 hours', () {
    final game = Game.start(words, Difficulty.hard, now);
    final later = now.add(const Duration(hours: 23));
    game.guess('nope', later);
    expect(game.isOver(now.add(const Duration(hours: 24))), isTrue);
    game.guess('at', later);
    expect(game.isOver(now.add(const Duration(hours: 46))), isFalse);
    expect(game.isOver(now.add(const Duration(hours: 47))), isTrue);
  });

  test('survives saving and loading', () {
    final game = Game.start(words, Difficulty.medium, now)
      ..guess('at', now)
      ..guess('nope', now);
    final loaded = Game.fromJson(words, game.toJson());
    expect(loaded.toJson(), game.toJson());
    expect(loaded.total, game.total);
    expect(loaded.guess('at', now), Guess.repeated);
  });

  test('bundled list matches the web game', () {
    final list = parseWords(File('assets/words.txt').readAsStringSync());
    expect(list.length, 26);
    expect(Game.start(list, Difficulty.hard, now).total, 53373);
  });
}
