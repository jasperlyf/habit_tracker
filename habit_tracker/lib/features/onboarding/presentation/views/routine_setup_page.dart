import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/features/routines/data/repositories/routine_repository_impl.dart';

class RoutineSetupPage extends StatefulWidget {
  const RoutineSetupPage({super.key});

  @override
  State<RoutineSetupPage> createState() => _RoutineSetupPageState();
}

class _RoutineSetupPageState extends State<RoutineSetupPage> {
  final _repo = RoutineRepositoryImpl();
  bool _loading = true;
  bool _morningSet = false;
  bool _eveningSet = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _repo.getRoutines();
      _morningSet = list.any((r) => r.name == 'Morning Routine');
      _eveningSet = list.any((r) => r.name == 'Evening Routine');
    } catch (e) {
      _error = 'Unable to load routines';
      _morningSet = false;
      _eveningSet = false;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _dot(bool done) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: done ? Colors.greenAccent : Colors.grey,
          shape: BoxShape.circle,
        ),
      );

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF2F2F3C);
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('Optional Routine Setup'),
        backgroundColor: background,
        surfaceTintColor: background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/main'),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Create quick routines',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Set up Morning or Evening routines now, or skip and start from Home.',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 24),
                  if (_error != null) ...[
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _ActionCard(
                    title: 'Morning Routine',
                    subtitle: _morningSet
                        ? 'Done — tap to view'
                        : 'Add wake-up habits like hydrate, stretch, plan.',
                    dot: _dot(_morningSet),
                    disabled: false,
                    onTap: () async {
                      if (!_morningSet) {
                        await context.push(
                          '/main/routine/create',
                          extra: {'initialName': 'Morning Routine'},
                        );
                      } else {
                        // Jump to routines tab; user can view it there.
                        context.go('/main');
                      }
                      await _load();
                    },
                  ),
                  const SizedBox(height: 12),
                  _ActionCard(
                    title: 'Evening Routine',
                    subtitle: _eveningSet
                        ? 'Done — tap to view'
                        : 'Add wind-down habits like reflect, unplug, prep.',
                    dot: _dot(_eveningSet),
                    disabled: false,
                    onTap: () async {
                      if (!_eveningSet) {
                        await context.push(
                          '/main/routine/create',
                          extra: {'initialName': 'Evening Routine'},
                        );
                      } else {
                        context.go('/main');
                      }
                      await _load();
                    },
                  ),
                  const SizedBox(height: 12),
                  _ActionCard(
                    title: 'Create another routine',
                    subtitle: 'Add any routine you like.',
                    dot: _dot(false),
                    disabled: false,
                    onTap: () async {
                      await context.push('/main/routine/create');
                      await _load();
                    },
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => context.go('/main'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF49526B),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Skip → Home',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget dot;
  final bool disabled;
  final VoidCallback onTap;
  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.dot,
    required this.onTap,
    required this.disabled,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: disabled ? const Color(0xFF2F2F3C) : const Color(0xFF3C4252),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF49526B)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            dot,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            if (disabled)
              const Icon(Icons.lock, color: Colors.white38)
            else
              const Icon(Icons.chevron_right, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}
