import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/theme_selector_button.dart';
import '../../data/models/affirmation.dart';
import '../affirmations/affirmation_controller.dart';
import '../affirmations/affirmation_editor.dart';
import '../notifications/notification_settings_screen.dart';
import '../vision_board/vision_board_screen.dart';
import '../profile/profile_screen.dart';
import '../counter/affirmation_counter_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _openEditor(BuildContext context, WidgetRef ref,
      {Affirmation? item}) async {
    final result = await showModalBottomSheet<(String, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => AffirmationEditor(affirmation: item),
    );
    if (result == null || !context.mounted) return;
    final controller = ref.read(affirmationControllerProvider);
    if (item == null) {
      await controller.add(result.$1, result.$2);
    } else {
      await controller.update(item.id, result.$1, result.$2);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(affirmationControllerProvider);
    final active = controller.activeItems;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    return Scaffold(
      drawer: const _ManifestDrawer(),
      appBar: AppBar(
        leading: Builder(
            builder: (context) => IconButton(
                  icon: const Icon(Icons.menu_rounded),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  tooltip: 'Open menu',
                )),
        title: const Text('manifest',
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.7)),
        actions: [
          const ThemeSelectorButton(),
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Theme.of(context).colorScheme.surfaceContainerHighest
                    : Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.auto_awesome_rounded,
                  color: Theme.of(context).colorScheme.primary, size: 21),
            ),
          ),
        ],
      ),
      body: controller.isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: Theme.of(context).colorScheme.primary,
              ),
            )
          : SafeArea(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 12),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FutureBuilder<SharedPreferences>(
                              future: SharedPreferences.getInstance(),
                              builder: (context, snap) {
                                final p = snap.data;
                                final name = p
                                        ?.getString('manifest.profile.name')
                                        ?.trim() ??
                                    '';
                                final photo =
                                    p?.getString('manifest.profile.photo');
                                return Container(
                                    margin: const EdgeInsets.only(bottom: 20),
                                    padding: const EdgeInsets.all(15),
                                    decoration: BoxDecoration(
                                        color: Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Theme.of(context)
                                                .colorScheme
                                                .surfaceContainerHighest
                                            : Theme.of(context)
                                                .colorScheme
                                                .primaryContainer,
                                        borderRadius:
                                            BorderRadius.circular(22)),
                                    child: Row(children: [
                                      CircleAvatar(
                                          radius: 29,
                                          backgroundColor: Theme.of(context)
                                              .colorScheme
                                              .surface,
                                          backgroundImage: photo != null &&
                                                  File(photo).existsSync()
                                              ? FileImage(File(photo))
                                              : null,
                                          child: photo == null ||
                                                  !File(photo).existsSync()
                                              ? Icon(Icons.person_rounded,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .primary,
                                                  size: 28)
                                              : null),
                                      const SizedBox(width: 13),
                                      Expanded(
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                            Text(
                                                'Hi${name.isNotEmpty ? ', $name' : ''}, how are you doing?',
                                                style: const TextStyle(
                                                    fontSize: 17,
                                                    fontWeight:
                                                        FontWeight.w800)),
                                            const SizedBox(height: 3),
                                            Text(
                                                'Take a gentle moment for yourself.',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 12,
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurfaceVariant))
                                          ]))
                                    ]));
                              }),
                          Text('Make room for the life\nyou want to create.',
                              style: TextStyle(
                                  fontSize: 29,
                                  height: 1.16,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.8,
                                  color:
                                      Theme.of(context).colorScheme.onSurface)),
                          const SizedBox(height: 5),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Theme.of(context)
                                        .colorScheme
                                        .surfaceContainerHighest
                                    : Theme.of(context)
                                        .colorScheme
                                        .primaryContainer,
                                borderRadius: BorderRadius.circular(18)),
                            child: Row(children: [
                              Icon(Icons.auto_awesome_rounded,
                                  color: Theme.of(context).colorScheme.primary,
                                  size: 20),
                              const SizedBox(width: 11),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(
                                        '${active.length} active ${active.length == 1 ? 'affirmation' : 'affirmations'}',
                                        style: TextStyle(
                                            fontSize: 12.5,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 3),
                                    Text('Ready whenever you are',
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant)),
                                  ])),
                            ]),
                          ),
                          const SizedBox(height: 26),
                          Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Your affirmations',
                                    style: TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w700,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface)),
                                Row(mainAxisSize: MainAxisSize.min, children: [
                                  if (controller.items
                                      .any((item) => !item.isActive))
                                    TextButton(
                                      onPressed: () =>
                                          _showPaused(context, ref),
                                      child: Text(
                                          'Paused ${controller.items.where((item) => !item.isActive).length}',
                                          style: const TextStyle(fontSize: 11)),
                                    ),
                                  TextButton.icon(
                                    onPressed: () => _openEditor(context, ref),
                                    icon:
                                        const Icon(Icons.add_rounded, size: 18),
                                    label: const Text('Add new'),
                                    style: TextButton.styleFrom(
                                        foregroundColor: Theme.of(context)
                                            .colorScheme
                                            .primary),
                                  ),
                                ]),
                              ]),
                          const SizedBox(height: 5),
                        ],
                      ),
                    ),
                  ),
                  if (active.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child:
                          _EmptyState(onAdd: () => _openEditor(context, ref)),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 110),
                      sliver: SliverList.separated(
                        itemCount: active.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 13),
                        itemBuilder: (context, index) => _AffirmationCard(
                          item: active[index],
                          index: index,
                          onEdit: () =>
                              _openEditor(context, ref, item: active[index]),
                          onToggle: () =>
                              controller.toggleActive(active[index].id),
                          onDelete: () =>
                              _confirmDelete(context, ref, active[index]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, ref),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New affirmation'),
      ),
    );
  }

  Future<void> _showPaused(BuildContext context, WidgetRef ref) async {
    final paused = ref
        .read(affirmationControllerProvider)
        .items
        .where((item) => !item.isActive)
        .toList();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Paused affirmations'),
        content: SizedBox(
          width: double.maxFinite,
          child: paused.isEmpty
              ? const Text('No paused affirmations.')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: paused
                      .map((item) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(item.text,
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                            subtitle: Text(item.category),
                            trailing: IconButton(
                              tooltip: 'Reactivate',
                              icon: Icon(Icons.play_circle_outline_rounded,
                                  color: Theme.of(context).colorScheme.primary),
                              onPressed: () async {
                                await ref
                                    .read(affirmationControllerProvider)
                                    .toggleActive(item.id);
                                if (dialogContext.mounted)
                                  Navigator.pop(dialogContext);
                              },
                            ),
                          ))
                      .toList(),
                ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'))
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Affirmation item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete affirmation?'),
        content: const Text(
            'This reminder will be permanently removed from your collection.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton.tonal(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed == true)
      await ref.read(affirmationControllerProvider).delete(item.id);
  }
}

class _AffirmationCard extends StatelessWidget {
  const _AffirmationCard(
      {required this.item,
      required this.index,
      required this.onEdit,
      required this.onToggle,
      required this.onDelete});
  final Affirmation item;
  final int index;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    final bg = colors.surfaceContainerHighest;
    final foreground = colors.onSurface;
    return Container(
      padding: const EdgeInsets.fromLTRB(19, 17, 13, 15),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(23)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: dark
                  ? colors.surface
                  : colors.surfaceContainerHigh.withValues(alpha: .72),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(item.category,
                style: TextStyle(
                    fontSize: 10.5,
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700)),
          ),
          const Spacer(),
          PopupMenuButton<String>(
            tooltip: 'Affirmation options',
            icon: Icon(Icons.more_horiz_rounded,
                color: Theme.of(context).colorScheme.onSurface),
            onSelected: (value) {
              if (value == 'edit') onEdit();
              if (value == 'pause') onToggle();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'pause', child: Text('Deactivate')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ]),
        const SizedBox(height: 10),
        Text('“${item.text}”',
            style: TextStyle(
                fontSize: 18,
                height: 1.42,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: foreground)),
        const SizedBox(height: 13),
        Row(children: [
          Icon(Icons.check_circle_outline_rounded,
              size: 15, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 6),
          Text('Active',
              style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600)),
          const Spacer(),
          Text('NO. ${(index + 1).toString().padLeft(2, '0')}',
              style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.1,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700)),
        ]),
      ]),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(34),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    shape: BoxShape.circle),
                child: Icon(Icons.auto_awesome_rounded,
                    size: 34, color: Theme.of(context).colorScheme.primary)),
            const SizedBox(height: 18),
            Text('A little space for your intentions',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface)),
            const SizedBox(height: 8),
            Text(
                'Add your first affirmation. You can edit, pause or remove it whenever you like.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    height: 1.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 20),
            FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: const Text('Add an affirmation')),
          ]),
        ),
      );
}

class _ManifestDrawer extends StatelessWidget {
  const _ManifestDrawer();
  @override
  Widget build(BuildContext context) => Drawer(
        backgroundColor: Theme.of(context).colorScheme.surface,
        child: SafeArea(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 25),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? Theme.of(context)
                                        .colorScheme
                                        .surfaceContainerHighest
                                    : Theme.of(context)
                                        .colorScheme
                                        .primaryContainer,
                            borderRadius: BorderRadius.circular(16)),
                        child: Icon(Icons.spa_rounded,
                            color: Theme.of(context).colorScheme.primary,
                            size: 25)),
                    const SizedBox(height: 13),
                    Text('manifest',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                            letterSpacing: -0.7)),
                    Text('A space for what matters.',
                        style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 12)),
                  ]),
            ),
            const Divider(height: 1),
            _DrawerItem(
                icon: Icons.auto_awesome_outlined,
                label: 'Home',
                selected: true,
                onTap: () => Navigator.pop(context)),
            _DrawerItem(
                icon: Icons.grid_view_rounded,
                label: 'Vision board',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const VisionBoardScreen()));
                }),
            _DrawerItem(
                icon: Icons.touch_app_rounded,
                label: 'Affirmation counter',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const AffirmationCounterScreen()));
                }),
            _DrawerItem(
                icon: Icons.person_outline_rounded,
                label: 'My profile',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ProfileScreen()));
                }),
            _DrawerItem(
                icon: Icons.tune_rounded,
                label: 'Settings',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const NotificationSettingsScreen()));
                }),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Text(
                'MANIFEST  ·  VERSION 1.3',
                style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.1,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant
                      .withValues(alpha: .8),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ]),
        ),
      );

  void _showComingSoon(BuildContext context, String feature) {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$feature will be added in a later phase.')));
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.selected = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 5, 12, 5),
        child: ListTile(
          onTap: onTap,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          selected: selected,
          selectedTileColor: Theme.of(context).colorScheme.primaryContainer,
          leading: Icon(icon,
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurfaceVariant),
          title: Text(label,
              style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurface,
                  fontSize: 14)),
        ),
      );
}
