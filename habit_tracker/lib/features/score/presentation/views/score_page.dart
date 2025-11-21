import 'package:flutter/material.dart';

class ScorePage extends StatelessWidget {
  const ScorePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.timeline, size: 56),
          SizedBox(height: 12),
          Text('Score', style: TextStyle(fontSize: 18)),
          SizedBox(height: 8),
          Text('Streaks, completion %, and 7-day graph will appear here.'),
        ],
      ),
    );
  }
}
