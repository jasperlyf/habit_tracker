import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:habit_tracker/features/history/data/supabase_history_service.dart';
import 'package:habit_tracker/features/home/domain/repositories/habit_repository.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_bloc.dart';
import 'package:habit_tracker/features/home/presentation/bloc/habits_state.dart';
import 'package:habit_tracker/features/progress/data/daily_progress_service.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  final _historyService = SupabaseHistoryService();
  final _dailyProgressService = DailyProgressService();
  Future<_ProgressData>? _progressFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _progressFuture ??= _loadProgress();
  }

  Future<_ProgressData> _loadProgress() async {
    final repo = RepositoryProvider.of<HabitRepository>(context, listen: false);
    final habits = await repo.getHabits();
    final now = DateTime.now();
    final total = habits.length;
    final completed = habits.where((h) => h.completedToday).length;
    final monthStart = DateTime(now.year, now.month, 1);
    final nextMonth = DateTime(now.year, now.month + 1, 1);
    final monthCounts =
        await _historyService.fetchCheckinCounts(monthStart, nextMonth);
    final startOfWeek = _startOfWeek(now);
    final endOfWeek = startOfWeek.add(const Duration(days: 7));
    final weekCounts =
        await _historyService.fetchCheckinCounts(startOfWeek, endOfWeek);
    final weekSummaries = await _dailyProgressService.fetchSummaries(
      start: startOfWeek,
      end: endOfWeek,
    );
    final todayKey = DateTime(now.year, now.month, now.day);
    if (completed > 0) {
      if ((weekCounts[todayKey] ?? 0) < completed) {
        weekCounts[todayKey] = completed;
      }
      if ((monthCounts[todayKey] ?? 0) < completed) {
        monthCounts[todayKey] = completed;
      }
    }
    final weeklyStats = List.generate(7, (index) {
      final day = startOfWeek.add(Duration(days: index));
      final key = DateTime(day.year, day.month, day.day);
      final label = _weekdayLabel(day);
      final summary = weekSummaries[key];
      final totalForDay = summary?.totalHabits ?? total;
      final fallbackCount = weekCounts[key] ?? 0;
      final completedForDay =
          summary?.completedHabits ?? math.min(fallbackCount, totalForDay);
      return _DayStat(
        label: label,
        completed: completedForDay,
        total: totalForDay,
        date: day,
      );
    });
    final nonZeroStats = weeklyStats.where((stat) => stat.total > 0).toList();
    final avgPercent = nonZeroStats.isEmpty
        ? 0.0
        : nonZeroStats.fold<double>(
                0,
                (sum, stat) =>
                    sum + (stat.completed / stat.total)) /
            nonZeroStats.length;
    final bestStreak =
        habits.fold<int>(0, (max, h) => math.max(max, h.streak));
    return _ProgressData(
      totalHabits: total,
      completedToday: completed,
      week: weeklyStats,
      weekStart: startOfWeek,
      monthCounts: monthCounts,
      monthStart: monthStart,
      averagePercent: avgPercent,
      bestStreak: bestStreak,
    );
  }

  Future<void> _refresh() async {
    _setProgressFuture();
    await _progressFuture;
  }

  static DateTime _startOfWeek(DateTime date) {
    final delta = date.weekday - DateTime.monday;
    final monday = date.subtract(Duration(days: delta));
    return DateTime(monday.year, monday.month, monday.day);
  }

  static String _weekdayLabel(DateTime date) {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return labels[date.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: BlocListener<HabitsBloc, HabitsState>(
          listener: (context, state) {
            if (state is HabitsLoaded) {
              _setProgressFuture();
            }
          },
          child: FutureBuilder<_ProgressData>(
            future: _progressFuture,
            builder: (context, snapshot) {
            if (!snapshot.hasData) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Unable to load progress',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: Colors.white60),
                  ),
                );
              }
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data!;
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Chart',
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Track your progress over time.',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: Colors.white60),
                  ),
                  const SizedBox(height: 24),
                  _SummaryRow(
                    averagePercent: data.averagePercent,
                    bestStreak: data.bestStreak,
                  ),
                  const SizedBox(height: 20),
                  _WeeklyChartCard(
                    stats: data.week,
                    weekStart: data.weekStart,
                  ),
                  const SizedBox(height: 16),
                  _MonthlyCalendarCard(
                    counts: data.monthCounts,
                    monthStart: data.monthStart,
                  ),
                ],
              ),
            );
            },
          ),
        ),
      ),
    );
  }

  void _setProgressFuture() {
    setState(() {
      _progressFuture = _loadProgress();
    });
  }
}

String _formatDateRange(DateTime start, DateTime end) {
  final startLabel = '${_monthLabel(start.month)} ${start.day}';
  final endLabel =
      start.month == end.month ? '${end.day}' : '${_monthLabel(end.month)} ${end.day}';
  return '$startLabel – $endLabel';
}

String _monthLabel(int month) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return months[(month - 1).clamp(0, months.length - 1)];
}

DateTime _calendarGridStart(DateTime monthStart) {
  final delta = monthStart.weekday - DateTime.monday;
  return monthStart.subtract(Duration(days: delta));
}

DateTime _dayKey(DateTime date) => DateTime(date.year, date.month, date.day);

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class _ProgressData {
  final int totalHabits;
  final int completedToday;
  final List<_DayStat> week;
  final DateTime weekStart;
  final Map<DateTime, int> monthCounts;
  final DateTime monthStart;
  final double averagePercent;
  final int bestStreak;

  _ProgressData({
    required this.totalHabits,
    required this.completedToday,
    required this.week,
    required this.weekStart,
    required this.monthCounts,
    required this.monthStart,
    required this.averagePercent,
    required this.bestStreak,
  });
}

class _SummaryRow extends StatelessWidget {
  final double averagePercent;
  final int bestStreak;

  const _SummaryRow({
    required this.averagePercent,
    required this.bestStreak,
  });

  @override
  Widget build(BuildContext context) {
    final percentValue = (averagePercent * 100).clamp(0, 100).round();
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            label: 'Average',
            value: '$percentValue%',
            icon: Icons.trending_up_outlined,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            label: 'Best Streak',
            value: '$bestStreak',
            icon: Icons.local_fire_department_outlined,
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF1C1F24), Color(0xFF121419)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white70),
          const SizedBox(height: 16),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }
}

class _DayStat {
  final String label;
  final int completed;
  final int total;
  final DateTime date;

  const _DayStat({
    required this.label,
    required this.completed,
    required this.total,
    required this.date,
  });
}

class _WeeklyChartCard extends StatelessWidget {
  final List<_DayStat> stats;
  final DateTime weekStart;

  const _WeeklyChartCard({
    required this.stats,
    required this.weekStart,
  });

  @override
  Widget build(BuildContext context) {
    final rangeLabel = _formatDateRange(weekStart, weekStart.add(const Duration(days: 6)));
    const chartHeight = 140.0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF1C1F27), Color(0xFF14161C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'This week',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                rangeLabel,
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: chartHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: stats.map((stat) {
                final percent =
                    stat.total == 0 ? 0.0 : stat.completed / stat.total;
                final percentLabel = '${(percent * 100).round()}%';
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        percentLabel,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: percent,
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              width: 18,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF30D158),
                                    Color(0xFF248A3D),
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Column(
                        children: [
                          Text(
                            stat.label,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${stat.date.day}',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyCalendarCard extends StatelessWidget {
  final Map<DateTime, int> counts;
  final DateTime monthStart;

  const _MonthlyCalendarCard({
    required this.counts,
    required this.monthStart,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final displayStart = _calendarGridStart(monthStart);
    final days = List.generate(
      42,
      (index) => displayStart.add(Duration(days: index)),
    );
    final monthLabel = '${_monthLabel(monthStart.month)} ${monthStart.year}';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF1C1F27), Color(0xFF14161C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_today, color: Colors.white70, size: 18),
              const SizedBox(width: 8),
              Text(
                'Monthly overview',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                monthLabel,
                style: const TextStyle(
                  color: Colors.white60,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              _WeekdayLabel('Mon'),
              _WeekdayLabel('Tue'),
              _WeekdayLabel('Wed'),
              _WeekdayLabel('Thu'),
              _WeekdayLabel('Fri'),
              _WeekdayLabel('Sat'),
              _WeekdayLabel('Sun'),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1,
            ),
            itemCount: days.length,
            itemBuilder: (_, index) {
              final day = days[index];
              final key = _dayKey(day);
              final hasCheckin = (counts[key] ?? 0) > 0;
              final inMonth = day.month == monthStart.month;
              final isToday = _isSameDay(day, now);
              return _DayCell(
                day: day,
                inMonth: inMonth,
                hasCheckin: hasCheckin,
                isToday: isToday,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  final String label;

  const _WeekdayLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: Colors.white54,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime day;
  final bool inMonth;
  final bool hasCheckin;
  final bool isToday;

  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.hasCheckin,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final text = day.day.toString();
    Color textColor;
    BoxDecoration decoration;
    if (!inMonth) {
      textColor = Colors.white24;
      decoration = BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white.withOpacity(0.05),
      );
    } else if (hasCheckin) {
      decoration = BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          colors: [Color(0xFF30D158), Color(0xFF248A3D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF30D158).withOpacity(0.2),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      );
      textColor = Colors.white;
    } else {
      decoration = BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white.withOpacity(0.08),
        border: Border.all(
          color: isToday
              ? const Color(0xFF5AC8FA)
              : Colors.white.withOpacity(0.08),
        ),
      );
      textColor = Colors.white70;
    }

    return Container(
      decoration: decoration,
      child: Center(
        child: Text(
          text,
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
