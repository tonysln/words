import 'package:material_ui/material_ui.dart';

import 'game.dart';

class StartScreen extends StatefulWidget {
  const StartScreen({super.key, this.finished, required this.onStart});

  /// The game that just ran out of time, if any.
  final Game? finished;
  final ValueChanged<Difficulty> onStart;

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  late Difficulty _difficulty = widget.finished?.difficulty ?? Difficulty.easy;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final finished = widget.finished;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              spacing: 24,
              children: [
                Text(
                  finished == null
                      ? 'How many words can you name?'
                      : 'Time’s up! Words named: ${finished.count}',
                  style: text.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                SegmentedButton<Difficulty>(
                  showSelectedIcon: false,
                  segments: [
                    for (final d in Difficulty.values)
                      ButtonSegment(value: d, label: Text(d.label)),
                  ],
                  selected: {_difficulty},
                  onSelectionChanged: (s) =>
                      setState(() => _difficulty = s.single),
                ),
                FilledButton(
                  onPressed: () => widget.onStart(_difficulty),
                  child: const Text('Play'),
                ),
                Text(
                  'Find a new word every 24 hours to keep your game going.',
                  style: text.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
