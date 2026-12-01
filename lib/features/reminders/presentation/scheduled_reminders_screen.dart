import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/tickr_app_bar.dart';

class ScheduledRemindersScreen extends StatefulWidget {
  const ScheduledRemindersScreen({super.key});

  @override
  State<ScheduledRemindersScreen> createState() =>
      _ScheduledRemindersScreenState();
}

class _ScheduledRemindersScreenState extends State<ScheduledRemindersScreen>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('tickr/scheduled_reminders');
  late Future<List<_SavedReminder>> _reminders;

  Future<List<_SavedReminder>> _readReminders() async {
    final records =
        await _channel.invokeListMethod<Map<Object?, Object?>>('read') ??
        const [];
    return records.map(_SavedReminder.fromRecord).toList()
      ..sort((a, b) => a.trigger.compareTo(b.trigger));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reminders = _isSupported ? _readReminders() : Future.value(const []);
  }

  bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isSupported && state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final request = _readReminders();
    setState(() => _reminders = request);
    // FutureBuilder presents read errors and allows retrying.
    try {
      await request;
    } catch (_) {
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TickrAppBar(
        actions: [
          if (_isSupported)
            IconButton(
              tooltip: 'Refresh reminders',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: !_isSupported
          ? const Center(child: Text('Available on Android.'))
          : FutureBuilder<List<_SavedReminder>>(
              future: _reminders,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }
                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Could not read saved reminders. Tap Refresh to retry.',
                    ),
                  );
                }

                final reminders = snapshot.requireData;
                final localizations = MaterialLocalizations.of(context);
                final use24HourTime = MediaQuery.alwaysUse24HourFormatOf(
                  context,
                );
                final now = DateTime.now();
                return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: reminders.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(20, 26, 20, 10),
                        child: 
                        Text(
                          reminders.isEmpty
                                      ? 'NO NOTIFICATIONS SCHEDULED'
                                      :  'NOTIFICATIONS SCHEDULED ON THIS DEVICE.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: AppColors.textSecondary,
                        ),
                      )
                        
                      );
                    }

                    final reminder = reminders[index - 1];
                    final date = localizations.formatFullDate(reminder.trigger);
                    final time = localizations.formatTimeOfDay(
                      TimeOfDay.fromDateTime(reminder.trigger),
                      alwaysUse24HourFormat: use24HourTime,
                    );
                    final details = [
                      if (reminder.body.isNotEmpty) reminder.body,
                      '$date · $time',
                      if (!reminder.trigger.isAfter(now))
                        'Scheduled time has passed',
                    ];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: Material(
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: const BorderSide(
                            color: AppColors.outlineVariant,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Column(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.1,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.notifications_rounded,
                                      color: AppColors.primaryBright,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    // restrict to last 4 digits to avoid overflow on small screens
                                    'ID ${formatReminderId(reminder.id)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      reminder.title.isEmpty
                                          ? 'Reminder'
                                          : reminder.title,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                        height: 1.25,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      details.join('\n'),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}

class _SavedReminder {
  const _SavedReminder.fromData(this.id, this.title, this.body, this.trigger);

  factory _SavedReminder.fromRecord(Map<Object?, Object?> record) {
    return _SavedReminder.fromData(
      record['id'] as int,
      record['title'] as String,
      record['body'] as String,
      DateTime.fromMillisecondsSinceEpoch(record['triggerMillis'] as int),
    );
  }

  final int id;
  final String title;
  final String body;
  final DateTime trigger;
}

String formatReminderId(Object id) {
  final str = id.toString();
  if (str.length < 4) {
    return str.padLeft(4, '0');
  }
  return str.substring(str.length - 4);
}
