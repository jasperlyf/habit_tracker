import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/features/habits/presentation/views/habits_page.dart';
import 'package:habit_tracker/features/routines/data/repositories/routine_repository_impl.dart';
import 'package:habit_tracker/features/routines/presentation/bloc/routine_bloc.dart';
import 'package:habit_tracker/features/routines/presentation/bloc/routine_event.dart';
import 'package:habit_tracker/features/routines/presentation/views/routine_page.dart';
import 'package:habit_tracker/features/learn/presentation/views/learn_page.dart';
import 'package:habit_tracker/features/score/presentation/views/score_page.dart';
import 'package:habit_tracker/features/history/presentation/views/history_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _currentIndex = 0;

  static final List<Widget> _pages = <Widget>[
    const HabitsPage(),
    const RoutinePage(),
    const LearnPage(),
    const ScorePage(),
    const HistoryPage(),
  ];

  void _onTap(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ascent'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => context.go('/profile'),
          ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (_currentIndex == 1) {
            return BlocProvider(
              create: (_) =>
                  RoutineBloc(repository: RoutineRepositoryImpl())
                    ..add(LoadRoutines()),
              child: const RoutinePage(),
            );
          }
          return _pages[_currentIndex];
        },
      ),
      bottomNavigationBar: CupertinoTabBar(
        currentIndex: _currentIndex,
        onTap: _onTap,
        backgroundColor: Theme.of(context).primaryColor,
        activeColor: Colors.white,
        inactiveColor: Colors.white60,
        border: const Border(top: BorderSide.none),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.checklist), label: 'Habits'),
          BottomNavigationBarItem(icon: Icon(Icons.repeat), label: 'Routine'),
          BottomNavigationBarItem(icon: Icon(Icons.school), label: 'Learn'),
          BottomNavigationBarItem(icon: Icon(Icons.timeline), label: 'Score'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
        ],
      ),
    );
  }
}
