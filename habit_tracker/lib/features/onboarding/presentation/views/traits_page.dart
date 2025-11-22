import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class TraitsPage extends StatefulWidget {
  final bool returnToProfile;
  final List<String> initialSelected;
  const TraitsPage({
    super.key,
    this.returnToProfile = false,
    this.initialSelected = const [],
  });

  @override
  State<TraitsPage> createState() => _TraitsPageState();
}

class _TraitsPageState extends State<TraitsPage> {
  final List<String> _traits = const [
    'Discipline',
    'Consistency',
    'Patience',
    'Focus',
    'Courage',
    'Gratitude',
    'Empathy',
    'Curiosity',
    'Self-control',
    'Resilience',
    'Mindfulness',
    'Adaptability',
    'Integrity',
    'Kindness',
    'Honesty',
  ];

  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSelected.toSet();
  }

  bool get _overLimit => _selected.length > 5;
  bool get _hasSelection => _selected.isNotEmpty;

  void _toggle(String trait) {
    setState(() {
      if (_selected.contains(trait)) {
        _selected.remove(trait);
      } else if (_selected.length < 5) {
        _selected.add(trait);
      }
    });
  }

  void _next(BuildContext context) {
    if (!_hasSelection) return;
    context.go(
      '/onboarding/reflection',
      extra: {
        'traits': _selected.toList(),
        'returnToProfile': widget.returnToProfile,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF2F2F3C);
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('Choose Traits'),
        backgroundColor: background,
        surfaceTintColor: background,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pick 1-5 traits to focus on.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'These guide your habits and routines.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _traits.map((trait) {
                      final selected = _selected.contains(trait);
                      return ChoiceChip(
                        label: Text(trait),
                        selected: selected,
                        onSelected: (_) => _toggle(trait),
                        selectedColor: const Color(0xFF49526B),
                        backgroundColor: const Color(0xFF3C4252),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : Colors.white70,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_selected.length} selected',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  if (_overLimit)
                    const Text(
                      'Pick up to 5',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: (!_hasSelection || _overLimit)
                      ? null
                      : () => _next(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF49526B),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.white10,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Continue',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
