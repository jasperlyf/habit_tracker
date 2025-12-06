import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/features/habits/presentation/screens/home_page.dart';
import 'package:habit_tracker/features/history/presentation/screens/history_page.dart';
import 'package:habit_tracker/features/learn/presentation/screens/learn_page.dart';
import 'package:habit_tracker/features/progress/presentation/screens/progress_page.dart';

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
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;
    final onSurface = theme.colorScheme.onSurface;
    final accent = theme.colorScheme.primary;
    final borderColor = theme.colorScheme.outlineVariant.withOpacity(
      theme.brightness == Brightness.dark ? 0.2 : 0.3,
    );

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
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: surface.withOpacity(
                        theme.brightness == Brightness.dark ? 0.85 : 0.9,
                      ),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: borderColor, width: 0.6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: CupertinoTabBar(
                      currentIndex: _currentIndex,
                      onTap: _onTap,
                      backgroundColor: Colors.transparent,
                      activeColor: accent,
                      inactiveColor: onSurface.withOpacity(0.6),
                      border: const Border(top: BorderSide.none),
                      iconSize: 28,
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
          ),
        ],
      ),
    );
  }
}
