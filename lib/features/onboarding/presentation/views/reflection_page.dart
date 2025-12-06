import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/core/services/gemini_service.dart';
import 'package:habit_tracker/core/theme/app_theme.dart';
import 'package:habit_tracker/core/utils/identity_store.dart';
import 'package:habit_tracker/features/auth/data/supabase_profile_service.dart';

class ReflectionPage extends StatefulWidget {
  final List<String> traits;
  final bool returnToProfile;
  const ReflectionPage({
    super.key,
    required this.traits,
    this.returnToProfile = false,
  });

  @override
  State<ReflectionPage> createState() => _ReflectionPageState();
}

enum _StatementSource { ai, custom }

class _ReflectionPageState extends State<ReflectionPage> {
  final _controller = TextEditingController();
  late final List<String> _fallbackStatements;
  int _fallbackIndex = 0;

  bool _hasText = false;
  bool _loadingSuggestion = false;
  bool _polishing = false;
  bool _saving = false;
  String? _aiStatement;
  String? _error;
  _StatementSource _source = _StatementSource.ai;
  DateTime? _lastRequestAt;
  static const _requestCooldown = Duration(seconds: 4);

  @override
  void initState() {
    super.initState();
    _fallbackStatements = _buildDefaultStatements();
    _aiStatement =
        _fallbackStatements.isNotEmpty ? _fallbackStatements.first : null;
    _source = _aiStatement != null ? _StatementSource.ai : _StatementSource.custom;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _autoReflection() {
    if (widget.traits.isEmpty) {
      return 'I want to live my values daily and build consistent habits that match who I am becoming.';
    }
    final list = widget.traits.join(', ');
    return 'I chose $list because these traits define who I want to become. I will let my daily actions reflect them.';
  }

  List<String> _buildDefaultStatements() {
    final reflection = _polishText(_autoReflection());
    final traitList = widget.traits.join(', ');
    final core = widget.traits.isNotEmpty
        ? 'I am becoming the kind of person who embodies $traitList.'
        : 'I am becoming the kind of person who lives my values daily.';
    final action = widget.traits.isNotEmpty
        ? 'Each day I choose habits that reflect $traitList.'
        : 'Each day I choose habits that reflect who I want to be.';
    return [
      reflection,
      '$core $action',
      if (widget.traits.isNotEmpty)
        'My identity: $traitList. My commitment: consistent, intentional progress every day.',
    ].where((s) => s.trim().isNotEmpty).toList();
  }

  Future<void> _fetchSuggestion({bool force = false}) async {
    if (_loadingSuggestion && !force) return;
    final now = DateTime.now();
    if (!force &&
        _lastRequestAt != null &&
        now.difference(_lastRequestAt!) < _requestCooldown) {
      final remaining =
          _requestCooldown - now.difference(_lastRequestAt!);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please wait ${remaining.inSeconds + 1}s before generating another idea.',
          ),
        ),
      );
      return;
    }
    setState(() {
      _loadingSuggestion = true;
      _error = null;
      if (_source != _StatementSource.custom) {
        _source = _StatementSource.ai;
      }
    });
    _lastRequestAt = DateTime.now();
    try {
      final gemini = GeminiService();
      final response = await gemini.generate(prompt: _suggestionPrompt());
      final suggestion = _parseSuggestion(response.text) ?? _nextFallback();
      if (!mounted) return;
      setState(() {
        _aiStatement = suggestion;
        if (_aiStatement == null) {
          _source = _StatementSource.custom;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        final fallback = _nextFallback();
        _aiStatement = fallback;
        _error = 'Gemini error: ${e is GeminiException ? e.message : e.toString()}';
        if (fallback == null) {
          _source = _StatementSource.custom;
        }
      });
    } finally {
      if (mounted) {
        setState(() => _loadingSuggestion = false);
      }
    }
  }

  String _suggestionPrompt() {
    final traits = widget.traits.isNotEmpty
        ? widget.traits.join(', ')
        : 'discipline, focus, gratitude';
    return '''
You are an encouraging habit coach. Based on these personal traits: $traits,
write one concise first-person identity statement (one sentence).
The sentence should be inspiring but practical, suitable as a daily reminder.
Return only the sentence with no numbering or commentary.''';
  }

  String? _parseSuggestion(String text) {
    final lines = text
        .split(RegExp(r'[\r\n]+'))
        .map(
          (line) => line
              .replaceAll(RegExp(r'^\s*[\d\-\*\.)]+\s*'), '')
              .trim(),
        )
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.isEmpty) return null;
    return _polishText(lines.first);
  }

  String? _nextFallback() {
    if (_fallbackStatements.isEmpty) return null;
    final suggestion =
        _fallbackStatements[_fallbackIndex % _fallbackStatements.length];
    _fallbackIndex++;
    return suggestion;
  }

  String _polishText(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return '';
    final capitalized =
        trimmed[0].toUpperCase() + trimmed.substring(1).replaceAll('\n', ' ');
    final hasPunctuation = RegExp(r'[.!?]$').hasMatch(capitalized);
    return hasPunctuation ? capitalized : '$capitalized.';
  }

  void _onChanged(String value) {
    final hasContent = value.trim().isNotEmpty;
    setState(() {
      _hasText = hasContent;
      if (hasContent) {
        _source = _StatementSource.custom;
      } else if (_aiStatement != null) {
        _source = _StatementSource.ai;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Identity Reflection'),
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
                'Why these traits?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'This becomes your identity statement — a reminder of who you are becoming. Writing it down reinforces motivation and keeps your habits aligned with your values.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.traits
                    .map(
                      (t) => Chip(
                        label: Text(
                          t,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor: const Color(0xFF3C4252),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: _buildIdentityCard(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _canContinue ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF49526B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    _saving ? 'Saving…' : 'Continue',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _canContinue {
    if (_saving) return false;
    if (_source == _StatementSource.ai) {
      return _aiStatement != null && _aiStatement!.trim().isNotEmpty;
    }
    return _hasText;
  }

  Widget _buildIdentityCard() {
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
          const Text(
            'Identity statement',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Use AI suggestion'),
                selected: _source == _StatementSource.ai,
                onSelected: (_aiStatement == null || _loadingSuggestion)
                    ? null
                    : (selected) {
                        if (selected) {
                          setState(() => _source = _StatementSource.ai);
                        }
                      },
              ),
              ChoiceChip(
                label: const Text('My words'),
                selected: _source == _StatementSource.custom,
                onSelected: (selected) {
                  if (selected) {
                    setState(() => _source = _StatementSource.custom);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedCrossFade(
            crossFadeState: _source == _StatementSource.ai
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            duration: const Duration(milliseconds: 200),
            firstChild: _buildAiView(),
            secondChild: _buildCustomView(),
          ),
        ],
      ),
    );
  }

  Widget _buildAiView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF2B2F3C),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _source == _StatementSource.ai
                  ? Colors.white70
                  : const Color(0xFF3F465C),
            ),
          ),
          child: _loadingSuggestion
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : Text(
                  _aiStatement ??
                      'No suggestion available. Tap Generate to try again or switch to “My words”.',
                  style: const TextStyle(color: Colors.white, height: 1.35),
                ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ElevatedButton.icon(
              onPressed: _loadingSuggestion ? null : _fetchSuggestion,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3F465C),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Generate with AI'),
            ),
            if (_error != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _error!,
                  style:
                      const TextStyle(color: Colors.orangeAccent, fontSize: 12),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildCustomView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          maxLines: 5,
          onChanged: _onChanged,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText:
                'Example: I choose Discipline, Focus, and Resilience because...',
            hintStyle: const TextStyle(color: Colors.white54),
            filled: true,
            fillColor: const Color(0xFF3C4252),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFF49526B)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFF49526B)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _hasText && !_polishing ? _polishCustom : null,
          icon: _polishing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_fix_high),
          label: const Text('Polish my wording'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFF49526B)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Polish fixes grammar without changing your meaning.',
          style: TextStyle(color: Colors.white54, fontSize: 13),
        ),
      ],
    );
  }

  Future<void> _polishCustom() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _polishing = true);
    try {
      final gemini = GeminiService();
      final response = await gemini.generate(
        prompt:
            'Improve the grammar and clarity of this first-person identity statement without changing its meaning. Return only the corrected sentence.\n$text',
      );
      final polished = response.text.trim();
      if (polished.isNotEmpty) {
        _controller.text = _polishText(polished);
        _onChanged(_controller.text);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not polish text: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _polishing = false);
      }
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    String? statement;
    if (_source == _StatementSource.ai) {
      if (_aiStatement == null || _aiStatement!.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Refresh the AI suggestion first.')),
        );
        return;
      }
      statement = _aiStatement!;
    } else {
      if (!_hasText) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Write your statement to continue.')),
        );
        return;
      }
      statement = _polishText(_controller.text);
    }

    setState(() => _saving = true);
    try {
      await IdentityStore.instance.save(
        statement: statement,
        selectedTraits: widget.traits,
      );
      await SupabaseProfileService().upsertProfile(
        identityStatement: statement,
        traits: widget.traits,
      );
      if (!mounted) return;
      if (widget.returnToProfile) {
        context.go('/profile');
      } else {
        context.go('/onboarding/setup');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save identity: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}
