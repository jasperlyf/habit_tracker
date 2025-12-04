import 'package:flutter/material.dart';

class LearnPage extends StatelessWidget {
  const LearnPage({super.key});

  static final _featuredArticle = _LearnArticle(
    title: 'The 21-Day Myth: How Long Does It Really Take?',
    description:
        'Research shows it takes much longer than 21 days to form a habit. Discover the real timeline.',
    duration: '8 min read',
    category: 'Psychology',
    icon: Icons.menu_book_outlined,
  );

  static final List<_LearnArticle> _articles = [
    _LearnArticle(
      title: 'The Science of Habit Formation',
      description: 'Explore the cues, cravings, and rewards that shape habits.',
      duration: '5 min read',
      category: 'Psychology',
      icon: Icons.bubble_chart_outlined,
    ),
    _LearnArticle(
      title: 'Building Atomic Habits',
      description: 'Break big goals into daily, consistent actions.',
      duration: '8 min read',
      category: 'Strategy',
      icon: Icons.layers_outlined,
    ),
    _LearnArticle(
      title: 'Breaking Bad Habits',
      description: 'Understand the triggers behind negative routines.',
      duration: '6 min read',
      category: 'Behavior',
      icon: Icons.flash_off_outlined,
    ),
    _LearnArticle(
      title: 'The Power of Consistency',
      description: 'Stay patient and watch the compounding results.',
      duration: '4 min read',
      category: 'Motivation',
      icon: Icons.trending_up_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF0D0F13),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            Text(
              'Learn',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Curated insights on habit building.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white60,
              ),
            ),
            const SizedBox(height: 24),
            _FeaturedArticleCard(article: _featuredArticle),
            const SizedBox(height: 24),
            ..._articles.map(
              (article) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ArticleCard(article: article),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedArticleCard extends StatelessWidget {
  final _LearnArticle article;

  const _FeaturedArticleCard({required this.article});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF1C1F24), Color(0xFF121419)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.45),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'FEATURED',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 12,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            article.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            article.description,
            style: const TextStyle(color: Colors.white70, height: 1.4),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () {},
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Read Article'),
                SizedBox(width: 6),
                Icon(Icons.arrow_forward_ios, size: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ArticleCard extends StatelessWidget {
  final _LearnArticle article;

  const _ArticleCard({required this.article});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: const Color(0xFF15171B),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: const Color(0xFF1F2228),
            ),
            child: Icon(article.icon, color: Colors.white70),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 14, color: Colors.white54),
                    const SizedBox(width: 4),
                    Text(
                      article.duration,
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.bookmark_border, size: 14, color: Colors.white54),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        article.category,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.more_horiz,
              color: Colors.white54,
            ),
          ),
        ],
      ),
    );
  }
}

class _LearnArticle {
  final String title;
  final String description;
  final String duration;
  final String category;
  final IconData icon;

  const _LearnArticle({
    required this.title,
    required this.description,
    required this.duration,
    required this.category,
    required this.icon,
  });
}
