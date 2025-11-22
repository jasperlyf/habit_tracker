import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class RoutineSetupPage extends StatelessWidget {
  const RoutineSetupPage({super.key});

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
      body: Padding(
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
            _ActionCard(
              title: 'Create Morning Routine',
              subtitle: 'Add wake-up habits like hydrate, stretch, plan.',
              onTap: () => context.push(
                '/main/routine/create',
                extra: {'initialName': 'Morning Routine'},
              ),
            ),
            const SizedBox(height: 12),
            _ActionCard(
              title: 'Create Evening Routine',
              subtitle: 'Add wind-down habits like reflect, unplug, prep.',
              onTap: () => context.push(
                '/main/routine/create',
                extra: {'initialName': 'Evening Routine'},
              ),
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
  final VoidCallback onTap;
  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF3C4252),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF49526B)),
        ),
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
    );
  }
}
