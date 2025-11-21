import 'package:flutter/material.dart';

class LearnPage extends StatelessWidget {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        Card(
          child: ListTile(
            title: Text('Cue'),
            subtitle: Text('What triggers the habit?'),
          ),
        ),
        SizedBox(height: 8),
        Card(
          child: ListTile(
            title: Text('Craving'),
            subtitle: Text('The motivation behind the cue'),
          ),
        ),
        SizedBox(height: 8),
        Card(
          child: ListTile(
            title: Text('Response'),
            subtitle: Text('The action taken'),
          ),
        ),
        SizedBox(height: 8),
        Card(
          child: ListTile(
            title: Text('Reward'),
            subtitle: Text('Positive feedback'),
          ),
        ),
      ],
    );
  }
}
