import 'package:flutter/material.dart';

class LearnPage extends StatelessWidget {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Learning Hub',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 12),
              Text(
                'Bite-sized lessons on building smarter habits will live here soon.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Colors.white60),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView(
                  children: const [
                    _LessonCard(
                      title: 'Cue',
                      subtitle: 'Identify what triggers your habits',
                      icon: Icons.lightbulb_outline,
                      colors: [Color(0xFFFF9F0A), Color(0xFFFF453A)],
                    ),
                    SizedBox(height: 12),
                    _LessonCard(
                      title: 'Craving',
                      subtitle: 'Understand the motivation behind the cue',
                      icon: Icons.favorite_outline,
                      colors: [Color(0xFF30D158), Color(0xFF1ECB4F)],
                    ),
                    SizedBox(height: 12),
                    _LessonCard(
                      title: 'Response',
                      subtitle: 'Plan the action you want to take',
                      icon: Icons.check_circle_outline,
                      colors: [Color(0xFF64D2FF), Color(0xFF0A84FF)],
                    ),
                    SizedBox(height: 12),
                    _LessonCard(
                      title: 'Reward',
                      subtitle: 'Celebrate the progress you make',
                      icon: Icons.emoji_events_outlined,
                      colors: [Color(0xFFBF5AF2), Color(0xFFAF52DE)],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;

  const _LessonCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
