import 'package:flutter/material.dart';
import 'package:habit_tracker/features/auth/data/supabase_profile_service.dart';

class MasteryTargetPage extends StatefulWidget {
  const MasteryTargetPage({super.key});

  @override
  State<MasteryTargetPage> createState() => _MasteryTargetPageState();
}

class _MasteryTargetPageState extends State<MasteryTargetPage> {
  final _service = SupabaseProfileService();
  final _customController = TextEditingController();
  int _selected = 21;

  final List<int> _presets = const [21, 45, 60, 90];

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final custom = int.tryParse(_customController.text.trim());
    final target = custom != null && custom > 0 ? custom : _selected;
    await _service.updateMasteryTarget(target);
    if (!mounted) return;
    Navigator.of(context).pop(target);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mastery target'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose how many completions mark a habit as mastered.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presets.map((v) {
                final selected = _selected == v;
                return ChoiceChip(
                  label: Text('$v times'),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _selected = v;
                      _customController.clear();
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _customController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Custom target',
                hintText: 'Enter a number',
              ),
              onChanged: (v) {
                if (v.isNotEmpty) {
                  setState(() => _selected = -1);
                }
              },
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _save,
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
