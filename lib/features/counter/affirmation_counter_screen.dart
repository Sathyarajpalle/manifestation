import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class _CountItem {
  const _CountItem(
      {required this.id, required this.title, required this.count, this.goal});
  final String id, title;
  final int count;
  final int? goal;
  _CountItem copyWith(
          {String? title, int? count, int? goal, bool clearGoal = false}) =>
      _CountItem(
          id: id,
          title: title ?? this.title,
          count: count ?? this.count,
          goal: clearGoal ? null : (goal ?? this.goal));
  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'count': count, 'goal': goal};
  factory _CountItem.fromJson(Map<String, dynamic> j) => _CountItem(
      id: j['id'], title: j['title'], count: j['count'] ?? 0, goal: j['goal']);
}

class AffirmationCounterScreen extends StatefulWidget {
  const AffirmationCounterScreen({super.key});
  @override
  State<AffirmationCounterScreen> createState() =>
      _AffirmationCounterScreenState();
}

class _AffirmationCounterScreenState extends State<AffirmationCounterScreen> {
  static const _storageKey = 'manifest.affirmation_counters.v1';
  final _uuid = const Uuid();
  List<_CountItem> _items = [];
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      try {
        _items = (jsonDecode(raw) as List)
            .map((e) => _CountItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {
        _items = [];
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _storageKey, jsonEncode(_items.map((e) => e.toJson()).toList()));
  }

  Future<void> _change(String id, int delta) async {
    final i = _items.indexWhere((e) => e.id == id);
    if (i < 0) return;
    final next = (_items[i].count + delta).clamp(0, 2147483647).toInt();
    setState(() => _items[i] = _items[i].copyWith(count: next));
    await _save();
  }

  Future<void> _editor([_CountItem? existing]) async {
    final title = TextEditingController(text: existing?.title ?? '');
    final goal = TextEditingController(text: existing?.goal?.toString() ?? '');
    final result = await showDialog<(String, int?)>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: Text(
                  existing == null ? 'Create a counter' : 'Edit affirmation'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: title,
                    autofocus: true,
                    maxLines: 3,
                    decoration: const InputDecoration(
                        labelText: 'Your affirmation',
                        hintText: 'I am becoming the person I want to be')),
                const SizedBox(height: 12),
                TextField(
                    controller: goal,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Target count (optional)'))
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () {
                      final t = title.text.trim();
                      if (t.isNotEmpty)
                        Navigator.pop(ctx, (t, int.tryParse(goal.text.trim())));
                    },
                    child: const Text('Save'))
              ],
            ));
    title.dispose();
    goal.dispose();
    if (result == null) return;
    setState(() {
      if (existing == null) {
        _items.insert(
            0,
            _CountItem(
                id: _uuid.v4(), title: result.$1, count: 0, goal: result.$2));
      } else {
        final i = _items.indexWhere((e) => e.id == existing.id);
        if (i >= 0)
          _items[i] = _items[i].copyWith(
              title: result.$1, goal: result.$2, clearGoal: result.$2 == null);
      }
    });
    await _save();
  }

  Future<void> _delete(_CountItem item) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Delete this affirmation?'),
                content: const Text(
                    'Its saved repetition count will also be deleted.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Keep')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Delete'))
                ]));
    if (yes == true) {
      setState(() => _items.removeWhere((e) => e.id == item.id));
      await _save();
    }
  }

  Future<void> _open(_CountItem item) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => _RepetitionSpace(
            item: item,
            onTap: () => _change(item.id, 1),
            onMinus: () => _change(item.id, -1),
            onEdit: () => _editor(_items.firstWhere((e) => e.id == item.id)))));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Affirmation counter')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _editor,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New affirmation'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.spa_outlined, size: 56, color: cs.primary),
                        const SizedBox(height: 16),
                        const Text(
                          'Your intentions, one tap at a time.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 19, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Create an affirmation and open its own quiet space for repetition.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: _editor,
                          icon: const Icon(Icons.add),
                          label: const Text('Create your first affirmation'),
                        ),
                      ],
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 13,
                    mainAxisSpacing: 13,
                    childAspectRatio: .88,
                  ),
                  itemCount: _items.length,
                  itemBuilder: (ctx, i) {
                    final item = _items[i];
                    final bg = cs.surfaceContainerHighest;
                    return Material(
                      color: bg,
                      borderRadius: BorderRadius.circular(25),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _open(item),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 12, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.auto_awesome_rounded,
                                      size: 17),
                                  const Spacer(),
                                  PopupMenuButton<String>(
                                    padding: EdgeInsets.zero,
                                    onSelected: (v) {
                                      if (v == 'edit') _editor(item);
                                      if (v == 'delete') _delete(item);
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                          value: 'edit', child: Text('Edit')),
                                      PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Delete')),
                                    ],
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Text(
                                item.title,
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.35,
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${item.count}',
                                    style: TextStyle(
                                      fontSize: 31,
                                      height: 1,
                                      fontWeight: FontWeight.w800,
                                      color: cs.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 3),
                                    child: Text(
                                      'repetitions',
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: cs.onSurfaceVariant),
                                    ),
                                  ),
                                ],
                              ),
                              if (item.goal != null && item.goal! > 0) ...[
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(9),
                                  child: LinearProgressIndicator(
                                    value: (item.count / item.goal!)
                                        .clamp(0.0, 1.0)
                                        .toDouble(),
                                    minHeight: 5,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.touch_app_rounded,
                                      size: 14, color: cs.primary),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Tap to begin',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: cs.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _RepetitionSpace extends StatefulWidget {
  const _RepetitionSpace(
      {required this.item,
      required this.onTap,
      required this.onMinus,
      required this.onEdit});
  final _CountItem item;
  final Future<void> Function() onTap;
  final Future<void> Function() onMinus;
  final Future<void> Function() onEdit;
  @override
  State<_RepetitionSpace> createState() => _RepetitionSpaceState();
}

class _RepetitionSpaceState extends State<_RepetitionSpace>
    with SingleTickerProviderStateMixin {
  late int _count;
  late AnimationController _pulse;
  bool _showBurst = false;
  bool _celebrated = false;
  @override
  void initState() {
    super.initState();
    _count = widget.item.count;
    _celebrated = widget.item.goal != null && _count >= widget.item.goal!;
    _pulse = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 260),
        lowerBound: .0,
        upperBound: .08);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _increment() async {
    final previous = _count;
    setState(() {
      _count++;
      _showBurst = true;
    });
    _pulse.forward(from: 0).then((_) {
      if (mounted) _pulse.reverse();
    });
    Future<void>.delayed(const Duration(milliseconds: 620), () {
      if (mounted) setState(() => _showBurst = false);
    });
    await widget.onTap();
    final goal = widget.item.goal;
    if (!_celebrated &&
        goal != null &&
        goal > 0 &&
        previous < goal &&
        _count >= goal &&
        mounted) {
      _celebrated = true;
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (mounted) await _showGoalCelebration();
    }
  }

  Future<void> _showGoalCelebration() async {
    await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28)),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                const SizedBox(height: 8),
                TweenAnimationBuilder<double>(
                    tween: Tween(begin: .25, end: 1),
                    duration: const Duration(milliseconds: 720),
                    curve: Curves.elasticOut,
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                            color: Theme.of(dialogContext)
                                .colorScheme
                                .primaryContainer,
                            shape: BoxShape.circle),
                        child: Icon(Icons.celebration_rounded,
                            size: 44,
                            color:
                                Theme.of(dialogContext).colorScheme.primary))),
                const SizedBox(height: 18),
                const Text('You did it! ✨',
                    style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
                    textAlign: TextAlign.center),
                const SizedBox(height: 9),
                const Text(
                    'Congrats! You finished your target! Take a moment to celebrate this commitment. Keep going with your affirmations, one tap at a time.',
                    textAlign: TextAlign.center,
                    style: TextStyle(height: 1.45)),
              ]),
              actionsAlignment: MainAxisAlignment.center,
              actions: [
                FilledButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Keep growing'))
              ],
            ));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Your repetition space'),
        actions: [
          IconButton(
            onPressed: _count > 0
                ? () async {
                    setState(() => _count--);
                    await widget.onMinus();
                  }
                : null,
            icon: const Icon(Icons.remove_circle_outline_rounded),
            tooltip: 'Undo one repetition',
          ),
          IconButton(
            onPressed: widget.onEdit,
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit affirmation',
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _increment,
        child: Stack(
          children: [
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(30, 24, 30, 38),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.spa_rounded,
                          size: 34, color: cs.primary.withOpacity(.8)),
                      const SizedBox(height: 28),
                      Text(
                        'RETURN TO YOUR INTENTION',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 2.2,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '“${widget.item.title}”',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 27,
                          height: 1.42,
                          letterSpacing: -.5,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 44),
                      ScaleTransition(
                        scale: Tween<double>(begin: 1, end: 1.08).animate(
                          CurvedAnimation(
                              parent: _pulse, curve: Curves.easeOutBack),
                        ),
                        child: Container(
                          width: 174,
                          height: 174,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: cs.primaryContainer,
                            border: Border.all(
                                color: cs.primary.withOpacity(.22), width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: cs.primary.withOpacity(.10),
                                blurRadius: 35,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$_count',
                                style: TextStyle(
                                  fontSize: 54,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                  color: cs.primary,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                'REPETITIONS',
                                style: TextStyle(
                                  fontSize: 9,
                                  letterSpacing: 1.6,
                                  fontWeight: FontWeight.w800,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 42),
                      Text(
                        'Tap anywhere to repeat',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Icon(Icons.touch_app_rounded,
                          size: 21, color: cs.primary.withOpacity(.75)),
                      if (widget.item.goal != null &&
                          widget.item.goal! > 0) ...[
                        const SizedBox(height: 24),
                        Text('$_count of ${widget.item.goal}'),
                        const SizedBox(height: 7),
                        SizedBox(
                          width: 190,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: (_count / widget.item.goal!)
                                  .clamp(0.0, 1.0)
                                  .toDouble(),
                              minHeight: 5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 24,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: AnimatedSlide(
                  offset: _showBurst
                      ? const Offset(0, -0.35)
                      : const Offset(0, 0.35),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: _showBurst ? 1 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 9),
                        decoration: BoxDecoration(
                          color: cs.primary,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: cs.primary.withOpacity(.25),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Text(
                          '+1 ✨',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
