import 'package:flutter/material.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.history, size: 56),
          SizedBox(height: 12),
          Text('History', style: TextStyle(fontSize: 18)),
          SizedBox(height: 8),
          Text('Habits with 21+ completions and archive view.'),
        ],
      ),
    );
  }
}
