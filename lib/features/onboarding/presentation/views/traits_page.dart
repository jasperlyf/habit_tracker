import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/core/services/gemini_service.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';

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
  static const List<String> _baseTraits = [
    'Consistency',
    'Discipline',
    'Persistence',
    'Focus',
    'Routine',
    'Commitment',
    'Patience',
    'Resilience',
    'Awareness',
    'Action',
    'Simplicity',
    'Iteration',
    'Progress',
    'Reward',
    'Visualization',
    'Tracking',
    'Mindfulness',
    'Planning',
    'Adaptability',
    'Self-Control',
  ];

  late Set<String> _selected;
  List<String> _currentTraits = const [];
  bool _usingAiList = false;
  bool _loadingSuggestion = false;
  String? _aiError;
  DateTime? _lastRequestAt;
  static const _cooldown = Duration(seconds: 20);

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSelected.toSet();
    _fetchSuggestion(initial: true);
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

  Future<void> _fetchSuggestion({bool initial = false}) async {
    if (_loadingSuggestion) return;
    final now = DateTime.now();
    if (!initial &&
        _lastRequestAt != null &&
        now.difference(_lastRequestAt!) < _cooldown) {
      final remaining = _cooldown - now.difference(_lastRequestAt!);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please wait ${remaining.inSeconds + 1}s before asking again.',
          ),
        ),
      );
      return;
    }
    setState(() {
      _loadingSuggestion = true;
      _aiError = null;
    });
    if (!initial) {
      _lastRequestAt = DateTime.now();
    }
    try {
      final gemini = GeminiService();
      final response = await gemini.generate(
        prompt: _traitsPrompt(),
      );
      final parsed = _parseTraits(response.text);
      if (parsed.isEmpty) {
        throw const GeminiException('No traits found');
      }
      setState(() {
        _currentTraits = parsed;
        _selected = _selected.where((trait) => parsed.contains(trait)).toSet();
        _usingAiList = true;
      });
    } catch (e) {
      setState(() {
        final msg = e is GeminiException ? e.message : e.toString();
        _aiError = 'Unable to get suggestions: $msg';
        if (msg.toLowerCase().contains('too many')) {
          _lastRequestAt = DateTime.now();
        }
        if (_currentTraits.isEmpty) {
          _currentTraits = List<String>.from(_baseTraits);
        }
        _usingAiList = false;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingSuggestion = false;
          if (_currentTraits.isEmpty) {
            _currentTraits = List<String>.from(_baseTraits);
          }
          if (_currentTraits == _baseTraits) {
            _usingAiList = false;
          }
        });
      }
    }
  }

  String _traitsPrompt() {
    return '''
Generate 20 concise habit-building traits. Each trait should be one or two words describing a personal quality (e.g., Consistency, Focus). Return them as a numbered list, one trait per line.''';
  }

  List<String> _parseTraits(String text) {
    final set = <String>{};
    final lines = text
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty);

    for (final line in lines) {
      var cleaned = line;
      cleaned = cleaned.replaceAll(RegExp(r'^\d+[\).\s]*'), '');
      cleaned = cleaned.replaceAll('**', '');
      cleaned = cleaned.replaceAll(RegExp(r'^[\-\*\·]+'), '').trim();
      if (cleaned.isEmpty ||
          cleaned.toLowerCase().startsWith('here are') ||
          cleaned.toLowerCase().contains('here are')) {
        continue;
      }
      cleaned = cleaned.split(RegExp(r'[:–-]')).first.trim();
      cleaned = cleaned.replaceAll(RegExp(r'[^A-Za-z\s\-]'), '').trim();
      if (cleaned.isEmpty) continue;
      final normalized = cleaned.toLowerCase();
      if (set.contains(normalized)) continue;
      set.add(normalized);
      if (set.length >= 20) break;
    }

    if (set.isEmpty) return const [];
    return set
        .map(
          (entry) => entry
              .split(RegExp(r'\s+'))
              .where((w) => w.isNotEmpty)
              .map(
                (w) => w[0].toUpperCase() + (w.length > 1 ? w.substring(1) : ''),
              )
              .join(' '),
        )
        .toList();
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
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Choose Traits'),
        backgroundColor: AppTheme.background,
        surfaceTintColor: AppTheme.background,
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
                  child: Column(
                    children: [
                      _buildSuggestionCard(),
                      const SizedBox(height: 16),
                      if (_currentTraits.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      else
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: _currentTraits.map((trait) {
                            final selected = _selected.contains(trait);
                            return ChoiceChip(
                              label: Text(trait),
                              selected: selected,
                              onSelected: (_) => _toggle(trait),
                              selectedColor: AppTheme.surface,
                              backgroundColor: AppTheme.accent,
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : Colors.white70,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            );
                          }).toList(),
                        ),
                    ],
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

  Widget _buildSuggestionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1F2A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2B2F3C)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _loadingSuggestion ? null : () => _fetchSuggestion(),
              icon: _loadingSuggestion
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: const Text('Ask AI'),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _usingAiList
                ? 'Traits below were generated by AI. Pick up to five that fit you best.'
                : 'Tap “Ask AI” to load 20 personalized traits.',
            style: TextStyle(
              color: _usingAiList ? Colors.greenAccent : Colors.white70,
              fontSize: 13,
            ),
          ),
          if (_aiError != null) ...[
            const SizedBox(height: 8),
            Text(
              _aiError!,
              style: const TextStyle(
                color: Colors.orangeAccent,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
