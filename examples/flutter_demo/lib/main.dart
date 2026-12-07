import 'package:flutter/material.dart';

void main() => runApp(const MobileUiDemo());

const _paper = Color(0xFFF8F5EC);
const _ink = Color(0xFF243730);

class MobileUiDemo extends StatelessWidget {
  const MobileUiDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Field Notes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _ink, surface: _paper),
      ),
      home: const _Journal(),
    );
  }
}

class _Entry {
  const _Entry(this.id, this.date, this.title, this.description);

  final String id;
  final String date;
  final String title;
  final String description;
}

const _entries = [
  _Entry(
    'lake',
    '08 JUN  2026',
    'A quiet lake',
    'We paused at the water and watched the light change.',
  ),
  _Entry(
    'hills',
    '22 MAY  2026',
    'Out past the hills',
    'A short walk became an afternoon outside.',
  ),
  _Entry(
    'forest',
    '18 APR  2026',
    'At the edge of the woods',
    'We stood still for a moment before carrying on.',
  ),
  _Entry(
    'peaks',
    '10 APR  2026',
    'The high path',
    'Clouds passed over the ridge while we took a break.',
  ),
  _Entry(
    'morning',
    '03 APR  2026',
    'Before the town woke',
    'The fields were still quiet at first light.',
  ),
];

class _Journal extends StatefulWidget {
  const _Journal();

  @override
  State<_Journal> createState() => _JournalState();
}

class _JournalState extends State<_Journal> {
  bool _openingEntry = false;

  Future<void> _open(_Entry entry) async {
    if (_openingEntry) return;
    _openingEntry = true;
    final detail = _EntryPage(entry: entry);
    final Route<void> route = MediaQuery.disableAnimationsOf(context)
        ? PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => detail,
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          )
        : MaterialPageRoute<void>(builder: (_) => detail);
    try {
      await Navigator.of(context).push(route);
    } finally {
      _openingEntry = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              key: const Key('journal-list'),
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 36),
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 18),
                  child: Text(
                    'Field Notes',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 44,
                      fontFamily: 'serif',
                      height: 1.05,
                    ),
                  ),
                ),
                for (final entry in _entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Material(
                      color: Colors.white,
                      clipBehavior: Clip.antiAlias,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        key: ValueKey('open-${entry.id}'),
                        onTap: () => _open(entry),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _EntryPhoto(entry: entry, aspectRatio: 2.9),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                              child: _EntryLabel(entry: entry, titleSize: 24),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EntryPage extends StatelessWidget {
  const _EntryPage({required this.entry});

  final _Entry entry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: ValueKey('detail-${entry.id}'),
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 36),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: _EntryPhoto(entry: entry, aspectRatio: 1.12),
                ),
                const SizedBox(height: 22),
                _EntryLabel(entry: entry, titleSize: 38),
                const SizedBox(height: 14),
                Text(entry.description, style: const TextStyle(fontSize: 17)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EntryPhoto extends StatelessWidget {
  const _EntryPhoto({required this.entry, required this.aspectRatio});

  final _Entry entry;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final photo = AspectRatio(
      aspectRatio: aspectRatio,
      child: Image.asset(
        'assets/${entry.id}.jpg',
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return photo;
    return Hero(tag: entry.id, child: photo);
  }
}

class _EntryLabel extends StatelessWidget {
  const _EntryLabel({required this.entry, required this.titleSize});

  final _Entry entry;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          entry.date,
          style: const TextStyle(
            color: Color(0xFF486155),
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          entry.title,
          style: TextStyle(
            color: _ink,
            fontSize: titleSize,
            fontFamily: 'serif',
          ),
        ),
      ],
    );
  }
}
