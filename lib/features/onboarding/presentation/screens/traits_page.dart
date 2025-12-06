import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/app/theme.dart';
import 'package:habit_tracker/services/gemini_service.dart';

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
      final response = await gemini.generate(prompt: _traitsPrompt());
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
                (w) =>
                    w[0].toUpperCase() + (w.length > 1 ? w.substring(1) : ''),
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
    final bg = const Color(0xFF0C0F15);
    final textColor = Colors.white.withOpacity(0.9);
    final subtle = Colors.white.withOpacity(0.6);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: const Text('Choose Traits'),
        backgroundColor: bg,
        surfaceTintColor: bg,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pick 1-5 traits to focus on.',
                style: TextStyle(
                  color: textColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'These guide your habits and routines.',
                style: TextStyle(color: subtle),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSuggestionCard(subtle),
                      const SizedBox(height: 20),
                      if (_currentTraits.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(child: CupertinoActivityIndicator()),
                        )
                      else
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: _currentTraits
                              .map(_buildTraitChip)
                              .toList(),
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
                    style: TextStyle(color: subtle),
                  ),
                  if (_overLimit)
                    const Text(
                      'Pick up to 5',
                      style: TextStyle(color: CupertinoColors.systemRed),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              CupertinoButton(
                color: const Color(0xFF565E7C),
                borderRadius: BorderRadius.circular(18),
                disabledColor: const Color(0xFF2A2F40),
                onPressed: (!_hasSelection || _overLimit)
                    ? null
                    : () => _next(context),
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 12,
                ),
                child: const SizedBox(
                  width: double.infinity,
                  child: Center(
                    child: Text(
                      'Continue',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTraitChip(String trait) {
    final selected = _selected.contains(trait);
    final pillColor = selected
        ? const LinearGradient(
            colors: [Color(0xFF5561EB), Color(0xFF7F6AF7)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          )
        : const LinearGradient(colors: [Color(0xFF1B1F2A), Color(0xFF1B1F2A)]);
    final borderColor = selected ? Colors.transparent : const Color(0xFF343848);

    return GestureDetector(
      onTap: () => _toggle(trait),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          gradient: pillColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF7F6AF7).withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ]
              : const [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              const Icon(
                CupertinoIcons.check_mark_circled_solid,
                size: 18,
                color: Colors.white,
              ),
              const SizedBox(width: 8),
            ],
            Text(
              trait,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white.withOpacity(0.85),
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionCard(Color subtle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF151927), Color(0xFF111321)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFF222636)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AI Suggestions',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              CupertinoButton(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                onPressed:
                    _loadingSuggestion ? null : () => _fetchSuggestion(),
                borderRadius: BorderRadius.circular(12),
                color: Colors.white.withOpacity(0.05),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_loadingSuggestion)
                      const CupertinoActivityIndicator(radius: 7)
                    else
                      const Icon(
                        CupertinoIcons.sparkles,
                        size: 16,
                        color: Colors.white,
                      ),
                    const SizedBox(width: 6),
                    const Text(
                      'Ask AI',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _usingAiList
                ? 'Traits below were generated by AI. Pick up to five that fit you best.'
                : 'Tap “Ask AI” to load 20 personalized traits.',
            style: TextStyle(
              color: _usingAiList ? const Color(0xFF72FFBA) : subtle,
              fontSize: 13,
            ),
          ),
          if (_aiError != null) ...[
            const SizedBox(height: 8),
            Text(
              _aiError!,
              style: const TextStyle(
                color: CupertinoColors.systemOrange,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
