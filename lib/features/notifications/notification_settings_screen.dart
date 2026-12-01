import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../affirmations/affirmation_controller.dart';
import 'manifest_notification_service.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen>
    with WidgetsBindingObserver {
  bool _loading = true;
  bool _enabled = true;
  String _mode = 'smart';
  int _intervalMinutes = 120;
  TimeOfDay _start = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 21, minute: 0);
  int _quickMinutes = 30;
  final TextEditingController _quickMinutesController =
      TextEditingController(text: '30');
  List<TimeOfDay> _customTimes = [];
  Map<String, dynamic> _status = {};
  String? _message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshStatus();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final rawTimes =
        prefs.getStringList('manifest.notification.customTimes.v1') ??
            <String>[];
    final serviceStatus = await ManifestNotificationService.instance.status();
    if (!mounted) return;
    setState(() {
      _enabled = prefs.getBool('manifest.notification.enabled.v1') ?? true;
      _mode = prefs.getString('manifest.notification.mode.v1') ?? 'smart';
      _intervalMinutes =
          prefs.getInt('manifest.notification.intervalMinutes.v1') ?? 120;
      _start = _parseTime(prefs.getString('manifest.notification.start.v1'),
          const TimeOfDay(hour: 8, minute: 0));
      _end = _parseTime(prefs.getString('manifest.notification.end.v1'),
          const TimeOfDay(hour: 21, minute: 0));
      _quickMinutes =
          prefs.getInt('manifest.notification.quickMinutes.v1') ?? 30;
      _quickMinutesController.text = '$_quickMinutes';
      _customTimes = rawTimes
          .map(
              (value) => _parseTime(value, const TimeOfDay(hour: 9, minute: 0)))
          .toList()
        ..sort(_compareTimes);
      _status = serviceStatus;
      _loading = false;
    });
  }

  TimeOfDay _parseTime(String? value, TimeOfDay fallback) {
    if (value == null) return fallback;
    final parts = value.split(':');
    if (parts.length != 2) return fallback;
    return TimeOfDay(
        hour: int.tryParse(parts[0]) ?? fallback.hour,
        minute: int.tryParse(parts[1]) ?? fallback.minute);
  }

  String _formatTime(TimeOfDay value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  String _formatInterval(int minutes) {
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;
    if (remaining == 0) return '$hours hr';
    return '$hours hr $remaining min';
  }

  int _compareTimes(TimeOfDay a, TimeOfDay b) =>
      (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute);

  List<String> get _activeAffirmations => ref
      .read(affirmationControllerProvider)
      .activeItems
      .map((item) => item.text)
      .toList();

  Future<void> _refreshStatus() async {
    final result = await ManifestNotificationService.instance.status();
    if (mounted) setState(() => _status = result);
  }

  Future<void> _requestNotificationPermission() async {
    await ManifestNotificationService.instance.requestNotificationPermission();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await _refreshStatus();
    if (mounted)
      setState(() => _message = 'Notification permission status refreshed.');
  }

  Future<void> _requestExactAlarmPermission() async {
    await ManifestNotificationService.instance.requestExactAlarmPermission();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await _refreshStatus();
    if (mounted)
      setState(() => _message = 'Exact-alarm access status refreshed.');
  }

  Future<void> _saveSchedule() async {
    final affirmations = _activeAffirmations;
    if (_enabled && affirmations.isEmpty) {
      setState(() => _message =
          'Add at least one active affirmation before scheduling reminders.');
      return;
    }
    if (_mode == 'smart' &&
        (_end.hour * 60 + _end.minute) <= (_start.hour * 60 + _start.minute) &&
        _enabled) {
      setState(
          () => _message = 'The end time must be later than the start time.');
      return;
    }
    if (_mode == 'custom' && _customTimes.isEmpty && _enabled) {
      setState(() => _message = 'Add at least one custom time first.');
      return;
    }
    if (_mode == 'smart' &&
        (_intervalMinutes < 5 || _intervalMinutes > 1440) &&
        _enabled) {
      setState(() => _message =
          'Choose a notification interval between 5 minutes and 24 hours.');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('manifest.notification.enabled.v1', _enabled);
    await prefs.setString('manifest.notification.mode.v1', _mode);
    await prefs.setInt(
        'manifest.notification.intervalMinutes.v1', _intervalMinutes);
    await prefs.setString(
        'manifest.notification.start.v1', _formatTime(_start));
    await prefs.setString('manifest.notification.end.v1', _formatTime(_end));
    await prefs.setStringList('manifest.notification.customTimes.v1',
        _customTimes.map(_formatTime).toList());
    await ManifestNotificationService.instance.syncAffirmations(affirmations);
    if (_enabled) {
      await ManifestNotificationService.instance.configureDaily(
        mode: _mode,
        intervalMinutes: _intervalMinutes,
        startHour: _start.hour,
        startMinute: _start.minute,
        endHour: _end.hour,
        endMinute: _end.minute,
        customTimes: _customTimes.map(_formatTime).toList(),
        affirmations: affirmations,
      );
    } else {
      await ManifestNotificationService.instance.pauseDaily();
    }
    await _refreshStatus();
    if (mounted)
      setState(() => _message = _enabled
          ? 'Your daily reminder schedule has been saved.'
          : 'Daily reminders are paused.');
  }

  Future<void> _pickTime({bool start = false, bool end = false}) async {
    final initial = start
        ? _start
        : end
            ? _end
            : TimeOfDay.now();
    final selected =
        await showTimePicker(context: context, initialTime: initial);
    if (selected == null || !mounted) return;
    setState(() {
      if (start) {
        _start = selected;
      } else if (end) {
        _end = selected;
      } else {
        if (!_customTimes.any((time) => _compareTimes(time, selected) == 0))
          _customTimes.add(selected);
        _customTimes.sort(_compareTimes);
      }
    });
  }

  Future<void> _scheduleQuickReminder() async {
    final affirmations = _activeAffirmations;
    if (affirmations.isEmpty) {
      setState(() => _message = 'Add at least one active affirmation first.');
      return;
    }
    if (_quickMinutes < 1 || _quickMinutes > 10080) {
      setState(
          () => _message = 'Choose a reminder between 1 minute and 7 days.');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('manifest.notification.quickMinutes.v1', _quickMinutes);
    await ManifestNotificationService.instance
        .scheduleInMinutes(_quickMinutes, affirmations);
    await _refreshStatus();
    if (mounted)
      setState(() =>
          _message = 'One-time reminder scheduled in $_quickMinutes minutes.');
  }

  Future<void> _testNotification() async {
    final affirmations = _activeAffirmations;
    if (affirmations.isEmpty) {
      setState(() => _message = 'Add at least one active affirmation first.');
      return;
    }
    try {
      final result = await ManifestNotificationService.instance
          .showTestNotification(affirmations);
      if (!mounted) return;
      final shown = result['shown'] == true;
      final channelEnabled = result['channelEnabled'] == true;
      setState(() => _message = shown
          ? 'Test notification posted. If it is not visible, check Android notification history and the Manifest affirmations category.'
          : channelEnabled
              ? 'Android could not post the test notification. Please share this status with support.'
              : 'The Manifest notification channel is blocked. Enable it in Android notification settings.');
      await _refreshStatus();
    } on PlatformException catch (error) {
      if (mounted)
        setState(() => _message =
            'Android notification error: ${error.message ?? error.code}');
    } catch (error) {
      if (mounted)
        setState(() => _message = 'Could not send test notification: $error');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _quickMinutesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final notificationsAllowed = _status['notificationsEnabled'] == true;
    final exactAllowed = _status['exactAlarmsAllowed'] == true;
    return Scaffold(
      appBar: AppBar(title: const Text('Notification settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _introCard(),
          const SizedBox(height: 18),
          const SizedBox(height: 20),
          _sectionTitle('Permissions'),
          _settingsCard([
            _statusTile(
                'Notifications',
                notificationsAllowed ? 'Allowed' : 'Permission needed',
                notificationsAllowed),
            const Divider(height: 1),
            _statusTile(
                'Exact alarms',
                exactAllowed
                    ? 'Available'
                    : 'Not granted · reminders may be approximate',
                exactAllowed),
            if (_status.containsKey('notificationChannelEnabled')) ...[
              const Divider(height: 1),
              _statusTile(
                'Manifest notification channel',
                _status['notificationChannelEnabled'] == true
                    ? 'Enabled'
                    : 'Blocked or unavailable',
                _status['notificationChannelEnabled'] == true,
              ),
            ],
            const SizedBox(height: 10),
            if (!notificationsAllowed)
              SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                      onPressed: _requestNotificationPermission,
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Allow notifications'))),
            if (!exactAllowed)
              SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                      onPressed: _requestExactAlarmPermission,
                      icon: const Icon(Icons.alarm_rounded),
                      label: const Text('Allow exact alarms'))),
            if (notificationsAllowed && exactAllowed)
              Text('All required permissions are available.',
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 12)),
          ]),
          const SizedBox(height: 20),
          _sectionTitle('Daily reminders'),
          _settingsCard([
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeColor: Theme.of(context).colorScheme.primary,
              title: const Text('Enable daily reminders',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle:
                  const Text('Receive your affirmations throughout the day.'),
              value: _enabled,
              onChanged: (value) => setState(() => _enabled = value),
            ),
            if (_enabled) ...[
              const Divider(height: 18),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                      value: 'smart',
                      label: Text('Smart schedule'),
                      icon: Icon(Icons.auto_awesome_outlined)),
                  ButtonSegment(
                      value: 'custom',
                      label: Text('Custom times'),
                      icon: Icon(Icons.schedule_rounded)),
                ],
                selected: {_mode},
                onSelectionChanged: (value) =>
                    setState(() => _mode = value.first),
                showSelectedIcon: false,
              ),
              const SizedBox(height: 16),
              if (_mode == 'smart') ...[
                Text('Notification every',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: Slider(
                        value: _intervalMinutes.toDouble(),
                        min: 5,
                        max: 1440,
                        divisions: 287,
                        label: '$_intervalMinutes min',
                        activeColor: Theme.of(context).colorScheme.primary,
                        onChanged: (value) =>
                            setState(() => _intervalMinutes = value.round())),
                  ),
                  SizedBox(
                    width: 96,
                    child: Text(
                      _formatInterval(_intervalMinutes),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.primary),
                    ),
                  ),
                ]),
                Text('Choose 5 minutes to 24 hours between reminders.',
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const Text('Choose your reminder window',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                      child: _timeButton(
                          'Start', _start, () => _pickTime(start: true))),
                  const SizedBox(width: 10),
                  Expanded(
                      child:
                          _timeButton('End', _end, () => _pickTime(end: true)))
                ]),
                const SizedBox(height: 8),
                Text('Manifest spaces reminders evenly across this window.',
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ] else ...[
                Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Your reminder times',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      TextButton.icon(
                          onPressed: () => _pickTime(),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add time'))
                    ]),
                if (_customTimes.isEmpty)
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text('No times added yet.',
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant)))
                else
                  Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _customTimes
                          .map((time) => InputChip(
                              label: Text(time.format(context)),
                              onDeleted: () =>
                                  setState(() => _customTimes.remove(time))))
                          .toList()),
                const SizedBox(height: 6),
                Text('Each selected time repeats daily.',
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ],
            const SizedBox(height: 14),
            SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                    onPressed: _saveSchedule,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(_enabled
                        ? 'Save daily schedule'
                        : 'Pause daily reminders'))),
          ]),
          const SizedBox(height: 20),
          _sectionTitle('One-time reminder'),
          _settingsCard([
            Text(
                'Set a reminder from now. It will appear once and won’t change your daily schedule.',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.4,
                    fontSize: 13)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: TextField(
                      controller: _quickMinutesController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Minutes from now', suffixText: 'min'),
                      onChanged: (value) =>
                          _quickMinutes = int.tryParse(value) ?? 0)),
              const SizedBox(width: 10),
              FilledButton(
                  onPressed: _scheduleQuickReminder,
                  child: const Text('Schedule')),
            ]),
          ]),
          const SizedBox(height: 20),
          _sectionTitle('Test and manage'),
          _settingsCard([
            SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                    onPressed: _testNotification,
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: const Text('Send test notification'))),
            SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                    onPressed: () async {
                      await ManifestNotificationService.instance.cancelAll();
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setBool(
                          'manifest.notification.enabled.v1', false);
                      await _refreshStatus();
                      if (mounted)
                        setState(() {
                          _enabled = false;
                          _message =
                              'All scheduled reminders have been cancelled.';
                        });
                    },
                    icon: const Icon(Icons.pause_circle_outline),
                    label: const Text('Cancel all scheduled reminders'))),
            Text('Pending alarms: ${_status['pendingAlarms'] ?? '—'}',
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ]),
          if (_message != null) ...[
            const SizedBox(height: 16),
            Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14)),
                child: Text(_message!,
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface))),
          ],
          const SizedBox(height: 12),
          Text(
              'Android may delay reminders when battery restrictions or device-specific background limits are enabled. Exact timing also depends on Android alarm permission.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.4)),
        ],
      ),
    );
  }

  Widget _introCard() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(22)),
        child: Row(children: [
          Icon(Icons.notifications_active_outlined,
              size: 30, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 13),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('A gentle nudge, on your time',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface)),
                const SizedBox(height: 4),
                Text(
                    'Choose when Manifest should bring your affirmations back to you.',
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.35))
              ]))
        ]),
      );

  Widget _sectionTitle(String title) => Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(title,
          style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface)));
  Widget _settingsCard(List<Widget> children) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).dividerColor)),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: children));
  Widget _statusTile(String title, String subtitle, bool good) => ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: Icon(
          good ? Icons.check_circle_rounded : Icons.info_outline_rounded,
          color: good
              ? Theme.of(context).colorScheme.secondary
              : Theme.of(context).colorScheme.primary));
  Widget _timeButton(String label, TimeOfDay value, VoidCallback onTap) =>
      OutlinedButton(
          onPressed: onTap,
          child: Column(children: [
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
            Text(value.format(context),
                style: const TextStyle(fontWeight: FontWeight.w700))
          ]));
}
