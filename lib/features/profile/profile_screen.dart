import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/repositories/affirmation_repository.dart';
import '../../data/repositories/vision_board_repository.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override State<ProfileScreen> createState() => _ProfileScreenState();
}
class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  final _bio = TextEditingController();
  final _intention = TextEditingController();
  String? _photo;
  int _affirmations = 0, _boards = 0;
  bool _loading = true, _editing = false;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final a = await AffirmationRepository().load(); final b = await VisionBoardRepository().load();
    if (!mounted) return;
    setState(() { _name.text = p.getString('manifest.profile.name') ?? ''; _bio.text = p.getString('manifest.profile.bio') ?? ''; _intention.text = p.getString('manifest.profile.intention') ?? ''; _photo = p.getString('manifest.profile.photo'); _affirmations = a.length; _boards = b.length; _editing = _name.text.isEmpty && _bio.text.isEmpty && _intention.text.isEmpty; _loading = false; });
  }
  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('manifest.profile.name', _name.text.trim());
    await p.setString('manifest.profile.bio', _bio.text.trim());
    await p.setString('manifest.profile.intention', _intention.text.trim());
    if (mounted) setState(() => _editing = false);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your profile has been saved')));
  }
  Future<void> _pickPhoto() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 88, maxWidth: 1200); if (x == null) return;
    final d = await getApplicationDocumentsDirectory(); final dir = Directory('${d.path}/manifest_profile'); await dir.create(recursive: true);
    final file = await File(x.path).copy('${dir.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg');
    final p = await SharedPreferences.getInstance(); await p.setString('manifest.profile.photo', file.path);
    if (mounted) setState(() => _photo = file.path);
  }
  @override void dispose() { _name.dispose(); _bio.dispose(); _intention.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(appBar: AppBar(title: const Text('Your space'), actions: [if (!_editing) IconButton(onPressed: () => setState(() => _editing = true), icon: const Icon(Icons.edit_outlined), tooltip: 'Edit profile')]),
      body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.fromLTRB(22, 18, 22, 40), children: [
        Center(child: Column(children: [GestureDetector(onTap: _pickPhoto, child: Stack(children: [CircleAvatar(radius: 55, backgroundColor: Theme.of(context).colorScheme.primaryContainer, backgroundImage: _photo != null && File(_photo!).existsSync() ? FileImage(File(_photo!)) : null, child: _photo == null || !File(_photo!).existsSync() ? Icon(Icons.person_rounded, size: 48, color: Theme.of(context).colorScheme.primary) : null), Positioned(right: 0, bottom: 0, child: CircleAvatar(radius: 17, backgroundColor: Theme.of(context).colorScheme.primary, child: const Icon(Icons.edit_rounded, size: 17, color: Colors.white)))])), const SizedBox(height: 13), Text(_name.text.trim().isEmpty ? 'Your name, your story' : _name.text.trim(), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)), if (!_editing && _bio.text.trim().isNotEmpty) ...[const SizedBox(height: 5), Text(_bio.text.trim(), textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.4))], if (!_editing && _intention.text.trim().isNotEmpty) ...[const SizedBox(height: 12), Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13), decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer, borderRadius: BorderRadius.circular(18)), child: Column(children: [Text('MY INTENTION', style: TextStyle(fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary)), const SizedBox(height: 5), Text(_intention.text.trim(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.4, fontWeight: FontWeight.w600))]))]]) ),
        const SizedBox(height: 28),
        if (_editing) ...[_field('Display name', _name, 'What should we call you?'), const SizedBox(height: 14), _field('Bio', _bio, 'A little about you...', lines: 3, max: 160), const SizedBox(height: 14), _field('My intention', _intention, 'What are you welcoming into your life?', lines: 3, max: 180), const SizedBox(height: 18), FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check_rounded), label: const Text('Save changes'), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)))],
        Row(children: [Expanded(child: _stat(Icons.auto_awesome_outlined, '$_affirmations', 'Affirmations')), const SizedBox(width: 12), Expanded(child: _stat(Icons.grid_view_rounded, '$_boards', 'Vision boards'))]),
        const SizedBox(height: 24), Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer, borderRadius: BorderRadius.circular(20)), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.lock_outline_rounded, color: Theme.of(context).colorScheme.primary), const SizedBox(width: 12), Expanded(child: Text('Your profile stays on this device. No account or public profile is created.', style: TextStyle(height: 1.45, color: Theme.of(context).colorScheme.onSurface))) ])),
      ]));
  }
  Widget _field(String label, TextEditingController c, String hint, {int lines = 1, int max = 40}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 8), TextField(controller: c, maxLines: lines, maxLength: max, decoration: InputDecoration(hintText: hint, counterText: ''))]);
  Widget _stat(IconData icon, String value, String label) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: Theme.of(context).dividerColor)), child: Row(children: [Icon(icon, color: Theme.of(context).colorScheme.primary), const SizedBox(width: 10), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19)), Text(label, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant))]) ]));
}
