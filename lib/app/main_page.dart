import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/features/home/presentation/views/home_page.dart';
import 'package:habit_tracker/features/learn/presentation/views/learn_page.dart';
import 'package:habit_tracker/features/progress/presentation/views/progress_page.dart';
import 'package:habit_tracker/features/history/presentation/views/history_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _currentIndex = 0;

  static final List<Widget> _pages = <Widget>[
    const HomePage(),
    const LearnPage(),
    const ProgressPage(),
    const HistoryPage(),
  ];

  void _onTap(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          Positioned.fill(child: _pages[_currentIndex]),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF1E222B).withOpacity(0.95),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.25),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: CupertinoTabBar(
                    currentIndex: _currentIndex,
                    onTap: _onTap,
                    backgroundColor: Colors.transparent,
                    activeColor: Colors.white,
                    inactiveColor: Colors.white60,
                    border: const Border(top: BorderSide.none),
                    items: const [
                      BottomNavigationBarItem(
                        icon: Icon(Icons.checklist),
                        label: 'Home',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.menu_book_rounded),
                        label: 'Learn',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.show_chart_outlined),
                        label: 'Chart',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.history_toggle_off),
                        label: 'History',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
