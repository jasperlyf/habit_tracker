import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:habit_tracker/app/app.dart';
import 'package:habit_tracker/app/theme.dart';
import 'package:habit_tracker/core/database/app_database.dart';
import 'package:habit_tracker/core/database/daos/local_settings_dao.dart';
import 'package:habit_tracker/core/database/daos/local_subscription_dao.dart';
import 'package:habit_tracker/core/database/database_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final AppDatabase _db;
  late final LocalSettingsDao _settingsDao;
  late final LocalSubscriptionDao _subscriptionDao;
  late Future<_ProfileSnapshot> _snapshotFuture;

  @override
  void initState() {
    super.initState();
    _db = DatabaseProvider.instance;
    _settingsDao = LocalSettingsDao(_db);
    _subscriptionDao = LocalSubscriptionDao(_db);
    _snapshotFuture = _loadSnapshot();
  }

  Future<_ProfileSnapshot> _loadSnapshot() async {
    final settings = await _settingsDao.loadOrCreate();
    final sub =
        await _subscriptionDao.load() ?? await _subscriptionDao.createDefault();
    final habitCount = (await _db.select(_db.habits).get()).length;
    final routineCount = (await _db.select(_db.routines).get()).length;
    final completionCount = (await _db.select(_db.completionLogs).get()).length;
    final user = Supabase.instance.client.auth.currentUser;
    final username = user?.userMetadata?['username'] as String? ??
        user?.userMetadata?['full_name'] as String? ??
        user?.email?.split('@').first ??
        'User';
    final email = user?.email;
    return _ProfileSnapshot(
      settings: settings,
      subscription: sub,
      habitCount: habitCount,
      routineCount: routineCount,
      completionCount: completionCount,
      username: username,
      email: email,
    );
  }

  void _refresh() {
    setState(() {
      _snapshotFuture = _loadSnapshot();
    });
  }

  ThemeMode _themeFromSetting(LocalSetting setting) {
    switch (setting.theme) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      case 'light':
      default:
        return ThemeMode.light;
    }
  }

  Future<void> _updateTheme(_ProfileSnapshot snapshot, ThemeMode mode) async {
    final themeController = App.of(context);
    final value = mode.name;
    await _settingsDao.updateTheme(snapshot.settings, value);
    themeController.updateThemeMode(mode);
    _refresh();
  }

  Future<void> _toggleNotifications(
    _ProfileSnapshot snapshot,
    bool enabled,
  ) async {
    await _settingsDao.toggleNotifications(snapshot.settings, enabled);
    _refresh();
  }

  Future<void> _toggleBackup(_ProfileSnapshot snapshot, bool enabled) async {
    await _settingsDao.toggleBackup(snapshot.settings, enabled);
    _refresh();
  }

  Future<void> _markBackupNow(_ProfileSnapshot snapshot) async {
    await _settingsDao.updateLastBackup(
      snapshot.settings,
      DateTime.now().millisecondsSinceEpoch,
    );
    _refresh();
  }

  Future<void> _togglePremium(_ProfileSnapshot snapshot) async {
    final current = snapshot.subscription;
    final newData = LocalSubscription(
      id: current.id,
      plan: current.isPremium ? 'free' : 'premium',
      isPremium: !current.isPremium,
      expiresAt: current.isPremium
          ? null
          : DateTime.now()
                .add(const Duration(days: 365))
                .millisecondsSinceEpoch,
      lastSyncedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _subscriptionDao.upsert(newData);
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ProfileSnapshot>(
      future: _snapshotFuture,
      builder: (context, snapshot) {
        final theme = Theme.of(context);
        final tokens = AppTheme.of(context);
        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final data = snapshot.data!;
        final themeColor = theme.scaffoldBackgroundColor;
        final themeMode = _themeFromSetting(data.settings);
        final lastBackup = data.settings.lastBackupAt != null
            ? DateTime.fromMillisecondsSinceEpoch(data.settings.lastBackupAt!)
            : null;

        return Scaffold(
          backgroundColor: themeColor,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/main');
                        }
                      },
                      icon: const Icon(Icons.arrow_back_ios_new_rounded),
                      color: theme.colorScheme.onBackground,
                    ),
                    Text(
                      'Profile',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onBackground,
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 16),
                _UserCard(tokens: tokens, name: data.username, email: data.email),
                const SizedBox(height: 16),
                _OverviewCard(snapshot: data, tokens: tokens),
                const SizedBox(height: 20),
                _SectionCard(
                  tokens: tokens,
                  title: 'Local Settings',
                  children: [
                    SwitchListTile(
                      title: const Text('Notifications'),
                      subtitle: const Text('Local reminders & nudges'),
                      value: data.settings.notificationsEnabled,
                      onChanged: (val) => _toggleNotifications(data, val),
                    ),
                    SwitchListTile(
                      title: const Text('Backups'),
                      subtitle: Text(
                        lastBackup == null
                            ? 'No backup yet'
                            : 'Last backup ${TimeOfDay.fromDateTime(lastBackup).format(context)}',
                      ),
                      value: data.settings.backupEnabled,
                      onChanged: (val) => _toggleBackup(data, val),
                    ),
                    TextButton.icon(
                      onPressed: () => _markBackupNow(data),
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: const Text('Backup now'),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Theme'),
                      subtitle: Text(themeMode.name),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showThemePicker(data, themeMode),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _SectionCard(
                  tokens: tokens,
                  title: 'Subscription Cache',
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Plan'),
                      subtitle: Text(data.subscription.plan),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Premium'),
                      subtitle: Text(
                        data.subscription.isPremium ? 'Yes' : 'No',
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Expires'),
                      subtitle: Text(
                        data.subscription.expiresAt == null
                            ? 'N/A'
                            : DateTime.fromMillisecondsSinceEpoch(
                                data.subscription.expiresAt!,
                              ).toLocal().toString(),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _togglePremium(data),
                      child: Text(
                        data.subscription.isPremium
                            ? 'Downgrade to Free'
                            : 'Upgrade to Premium',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    await Supabase.instance.client.auth.signOut();
                    if (!context.mounted) return;
                    context.go('/auth');
                  },
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showThemePicker(_ProfileSnapshot snapshot, ThemeMode current) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: ThemeMode.values
                .map(
                  (mode) => RadioListTile<ThemeMode>(
                    title: Text(mode.name),
                    value: mode,
                    groupValue: current,
                    onChanged: (value) {
                      if (value == null) return;
                      Navigator.of(ctx).pop();
                      _updateTheme(snapshot, value);
                    },
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }
}

class _ProfileSnapshot {
  _ProfileSnapshot({
    required this.settings,
    required this.subscription,
    required this.habitCount,
    required this.routineCount,
    required this.completionCount,
    required this.username,
    this.email,
  });

  final LocalSetting settings;
  final LocalSubscription subscription;
  final int habitCount;
  final int routineCount;
  final int completionCount;
  final String username;
  final String? email;
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.snapshot, required this.tokens});

  final _ProfileSnapshot snapshot;
  final AppThemeData tokens;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _MetricCard(title: 'Habits', value: snapshot.habitCount.toString()),
      _MetricCard(title: 'Routines', value: snapshot.routineCount.toString()),
      _MetricCard(title: 'Logs', value: snapshot.completionCount.toString()),
    ];
    return Container(
      padding: tokens.cardPadding,
      decoration: BoxDecoration(
        borderRadius: tokens.cardRadius,
        gradient: tokens.highlightGradient,
        boxShadow: tokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Local data overview',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: tokens.onPrimary,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: cards,
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.tokens, required this.name, this.email});

  final AppThemeData tokens;
  final String name;
  final String? email;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: tokens.cardPadding,
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: tokens.cardRadius,
        boxShadow: tokens.surfaceShadow,
        border: Border.all(color: tokens.accent.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
          if (email != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                email!,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.tokens, required this.title, required this.children});

  final AppThemeData tokens;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: tokens.cardPadding,
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: tokens.cardRadius,
        border: Border.all(color: tokens.accent.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTheme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: tokens.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: tokens.onPrimary.withOpacity(0.8),
                ),
          ),
        ],
      ),
    );
  }
}
