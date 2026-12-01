import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:video_player/video_player.dart';
import '../../data/models/vision_board.dart';
import '../../data/repositories/vision_board_repository.dart';

class VisionBoardScreen extends StatefulWidget {
  const VisionBoardScreen({super.key});
  @override
  State<VisionBoardScreen> createState() => _VisionBoardScreenState();
}

class _VisionBoardScreenState extends State<VisionBoardScreen> {
  final _repository = VisionBoardRepository();
  final _picker = ImagePicker();
  final _uuid = const Uuid();
  List<VisionBoard> _boards = [];
  bool _loading = true;
  String _layout = 'scroll';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final boards = await _repository.load();
    if (!mounted) return;
    setState(() {
      _boards = boards;
      _loading = false;
    });
  }

  Future<void> _save() => _repository.save(_boards);

  Future<void> _createBoard() async {
    final controller = TextEditingController(text: 'My vision board');
    XFile? selectedCover;
    final result = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
              builder: (dialogContext, setDialogState) => AlertDialog(
                title: const Text('Create a board'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: controller,
                      autofocus: true,
                      maxLength: 40,
                      decoration: const InputDecoration(
                          hintText: 'Give your board a name')),
                  const SizedBox(height: 12),
                  if (selectedCover != null)
                    ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(File(selectedCover!.path),
                            height: 112,
                            width: double.infinity,
                            fit: BoxFit.cover)),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await _picker.pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 88,
                          maxWidth: 2200);
                      if (picked != null)
                        setDialogState(() => selectedCover = picked);
                    },
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(selectedCover == null
                        ? 'Choose an optional cover'
                        : 'Change cover image'),
                  ),
                  if (selectedCover != null)
                    TextButton.icon(
                        onPressed: () =>
                            setDialogState(() => selectedCover = null),
                        icon: const Icon(Icons.close),
                        label: const Text('Remove cover')),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Without a custom cover, the first image you add will become the preview.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () =>
                          Navigator.pop(dialogContext, controller.text.trim()),
                      child: const Text('Create'))
                ],
              ),
            ));
    controller.dispose();
    if (result == null || result.trim().isEmpty) return;
    String? coverPath;
    if (selectedCover != null) {
      try {
        coverPath = await _persistImage(selectedCover!);
      } catch (_) {
        coverPath = null;
      }
    }
    final board = VisionBoard(
        id: _uuid.v4(),
        title: result.trim(),
        createdAt: DateTime.now(),
        coverImagePath: coverPath);
    setState(() => _boards = [board, ..._boards]);
    await _save();
    if (mounted) _openBoard(board.id);
  }

  Future<String> _persistImage(XFile image) async {
    final directory = await getApplicationDocumentsDirectory();
    final targetDirectory =
        Directory('${directory.path}/manifest_vision_board');
    await targetDirectory.create(recursive: true);
    final extension =
        image.path.contains('.') ? '.${image.path.split('.').last}' : '.jpg';
    final target = '${targetDirectory.path}/${_uuid.v4()}$extension';
    return (await File(image.path).copy(target)).path;
  }

  Future<void> _addImages(String boardId) async {
    final images =
        await _picker.pickMultiImage(imageQuality: 88, maxWidth: 2200);
    if (images.isEmpty) return;
    final added = <VisionBoardImage>[];
    for (final image in images) {
      try {
        added.add(
            VisionBoardImage(id: _uuid.v4(), path: await _persistImage(image)));
      } catch (_) {
        /* Keep the remaining selected images if one cannot be copied. */
      }
    }
    setState(() => _boards = _boards
        .map((board) => board.id == boardId
            ? board.copyWith(images: [...board.images, ...added])
            : board)
        .toList());
    await _save();
  }

  Future<void> _addVideo(String boardId) async {
    final video = await _picker.pickVideo(
        source: ImageSource.gallery, maxDuration: const Duration(minutes: 5));
    if (video == null) return;
    final directory = await getApplicationDocumentsDirectory();
    final targetDirectory =
        Directory('${directory.path}/manifest_vision_board');
    await targetDirectory.create(recursive: true);
    final extension =
        video.path.contains('.') ? '.${video.path.split('.').last}' : '.mp4';
    final target = '${targetDirectory.path}/${_uuid.v4()}$extension';
    final saved = await File(video.path).copy(target);
    setState(() => _boards = _boards
        .map((board) => board.id == boardId
            ? board.copyWith(images: [
                ...board.images,
                VisionBoardImage(
                    id: _uuid.v4(), path: saved.path, mediaType: 'video')
              ])
            : board)
        .toList());
    await _save();
  }

  Future<void> _editCaption(String boardId, VisionBoardImage image) async {
    final text = TextEditingController(text: image.caption);
    String frame = image.frame;
    String style = image.captionStyle;
    double size = image.fontSize;
    bool bold = image.bold;
    int captionColor = image.captionColor;

    final result = await showModalBottomSheet<VisionBoardImage>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              22, 22, 22, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Style your moment',
                    style: Theme.of(ctx)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                TextField(
                    controller: text,
                    maxLength: 120,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        hintText: 'Add a caption or intention')),
                const SizedBox(height: 12),
                const Text('Picture frame',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                    spacing: 8,
                    children: [
                      'traditional_walnut',
                      'traditional_wheat',
                      'traditional_brass',
                      'traditional_black',
                      'floral_polaroid',
                      'botanical_sage',
                      'scrapbook_rose',
                      'linen_matte',
                      'rose_gold',
                      'silver',
                      'midnight',
                      'sky',
                      'sunset',
                      'shadow',
                      'rounded',
                      'polaroid',
                      'vintage',
                      'minimal',
                      'botanical',
                      'film',
                      'lace'
                    ]
                        .map((v) => ChoiceChip(
                              label: Text({
                                    'traditional_walnut': 'Gallery · Walnut',
                                    'traditional_wheat': 'Gallery · Wheat',
                                    'traditional_brass': 'Gallery · Brass',
                                    'traditional_black': 'Gallery · Black',
                                    'floral_polaroid': 'Floral Polaroid',
                                    'botanical_sage': 'Botanical Sage',
                                    'scrapbook_rose': 'Rose Scrapbook',
                                    'linen_matte': 'Linen Matte',
                                    'rose_gold': 'Rose gold',
                                    'silver': 'Silver',
                                    'midnight': 'Midnight',
                                    'sky': 'Sky',
                                    'sunset': 'Sunset',
                                    'shadow': 'Soft shadow',
                                    'film': 'Film strip',
                                    'botanical': 'Botanical',
                                    'lace': 'Lace'
                                  }[v] ??
                                  v[0].toUpperCase() + v.substring(1)),
                              selected: frame == v,
                              onSelected: (_) => setSheet(() => frame = v),
                            ))
                        .toList()),
                const SizedBox(height: 12),
                const Text('Caption style',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                    spacing: 8,
                    children: [
                      'serif',
                      'handwritten',
                      'modern',
                      'elegant',
                      'typewriter',
                      'soft',
                      'condensed',
                      'classic',
                      'casual',
                      'small_caps'
                    ]
                        .map((v) => ChoiceChip(
                              label: Text({
                                    'small_caps': 'Small caps',
                                    'typewriter': 'Typewriter',
                                    'handwritten': 'Handwritten',
                                    'condensed': 'Condensed'
                                  }[v] ??
                                  v[0].toUpperCase() + v.substring(1)),
                              selected: style == v,
                              onSelected: (_) => setSheet(() => style = v),
                            ))
                        .toList()),
                const SizedBox(height: 8),
                Row(children: [
                  const Text('Text size'),
                  Expanded(
                      child: Slider(
                          value: size,
                          min: 11,
                          max: 24,
                          divisions: 13,
                          onChanged: (v) => setSheet(() => size = v))),
                  Text(size.round().toString()),
                ]),
                const SizedBox(height: 8),
                const Text('Caption colour',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                    spacing: 12,
                    children: [
                      0xFF393442,
                      0xFF76658F,
                      0xFF9A5D54,
                      0xFF52715F,
                      0xFFFFFFFF
                    ]
                        .map((c) => GestureDetector(
                              onTap: () => setSheet(() => captionColor = c),
                              child: CircleAvatar(
                                  radius: 15,
                                  backgroundColor: Color(c),
                                  child: captionColor == c
                                      ? Icon(Icons.check,
                                          size: 16,
                                          color: c == 0xFFFFFFFF
                                              ? Colors.black
                                              : Colors.white)
                                      : null),
                            ))
                        .toList()),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Bold caption'),
                    value: bold,
                    onChanged: (v) => setSheet(() => bold = v)),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(
                          ctx,
                          image.copyWith(
                              caption: text.text.trim(),
                              frame: frame,
                              captionStyle: style,
                              fontSize: size,
                              bold: bold,
                              captionColor: captionColor)),
                      child: const Text('Save style'),
                    )),
              ],
            ),
          ),
        ),
      ),
    );
    text.dispose();
    if (result == null) return;
    setState(() => _boards = _boards
        .map((board) => board.id != boardId
            ? board
            : board.copyWith(
                images: board.images
                    .map((item) => item.id == image.id ? result : item)
                    .toList()))
        .toList());
    await _save();
  }

  Future<void> _deleteImage(String boardId, VisionBoardImage image) async {
    setState(() => _boards = _boards
        .map((board) => board.id != boardId
            ? board
            : board.copyWith(
                images:
                    board.images.where((item) => item.id != image.id).toList()))
        .toList());
    await _save();
    try {
      await File(image.path).delete();
    } catch (_) {}
  }

  Future<void> _deleteBoard(VisionBoard board) async {
    final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Delete this board?'),
              content: Text(
                  '“${board.title}” and its saved images will be removed.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel')),
                FilledButton.tonal(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Delete'))
              ],
            ));
    if (confirm != true) return;
    setState(() => _boards.removeWhere((item) => item.id == board.id));
    await _save();
    for (final image in board.images) {
      try {
        await File(image.path).delete();
      } catch (_) {}
    }
    if (board.coverImagePath != null &&
        !board.images.any((item) => item.path == board.coverImagePath)) {
      try {
        await File(board.coverImagePath!).delete();
      } catch (_) {}
    }
  }

  void _openBoard(String id) {
    final board = _boards.firstWhere((item) => item.id == id);
    Navigator.of(context)
        .push(MaterialPageRoute(
            builder: (_) => _VisionBoardDetailScreen(
                  board: board,
                  onAdd: () => _addImages(id),
                  onAddVideo: () => _addVideo(id),
                  onCaption: (image) => _editCaption(id, image),
                  onDeleteImage: (image) => _deleteImage(id, image),
                  onRefresh: () => _boards.firstWhere((item) => item.id == id),
                )))
        .then((_) => _load());
  }

  Widget _boardCard(VisionBoard board) {
    final coverPath = board.effectiveCoverPath;
    VisionBoardImage? coverItem;
    for (final item in board.images) {
      if (item.path == coverPath) {
        coverItem = item;
        break;
      }
    }
    final coverIsVideo = coverItem?.mediaType == 'video';
    return InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openBoard(board.id),
        onLongPress: () => _deleteBoard(board),
        child: Container(
            decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest
                    .withOpacity(.55),
                borderRadius: BorderRadius.circular(20)),
            clipBehavior: Clip.antiAlias,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: coverPath != null && File(coverPath).existsSync()
                      ? coverIsVideo
                          ? const ColoredBox(
                              color: Color(0xFF292432),
                              child: Center(
                                  child: Icon(Icons.play_circle_fill_rounded,
                                      color: Colors.white, size: 48)))
                          : Image.file(File(coverPath),
                              fit: BoxFit.cover, alignment: Alignment.center)
                      : Container(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          child: Icon(Icons.photo_library_outlined,
                              size: 38,
                              color: Theme.of(context).colorScheme.primary))),
              Padding(
                  padding: const EdgeInsets.fromLTRB(13, 12, 10, 13),
                  child: Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(board.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 3),
                          Text(
                              '${board.images.length} ${board.images.length == 1 ? 'item' : 'items'}',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant))
                        ])),
                    IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Delete board',
                        onPressed: () => _deleteBoard(board),
                        icon: const Icon(Icons.more_horiz_rounded))
                  ]))
            ])));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Vision board')),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: _createBoard,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create board')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _boards.isEmpty
                ? Center(
                    child: Padding(
                        padding: const EdgeInsets.all(32),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.auto_awesome_mosaic_outlined,
                              size: 54,
                              color: Theme.of(context).colorScheme.primary),
                          const SizedBox(height: 16),
                          const Text('A space for the things you imagine',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Text(
                              'Collect images, add a few words and create a visual reminder of what matters to you.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                  height: 1.5)),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                              onPressed: _createBoard,
                              icon: const Icon(Icons.add),
                              label: const Text('Create your first board')),
                        ])))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
                    children: [
                        Text(
                            'A collection of places, feelings and futures you want to move towards.',
                            style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                height: 1.5)),
                        const SizedBox(height: 12),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              const Text('View',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(width: 8),
                              SegmentedButton<String>(
                                  segments: const [
                                    ButtonSegment(
                                        value: 'scroll', label: Text('Scroll')),
                                    ButtonSegment(
                                        value: 'grid2', label: Text('Grid 2')),
                                  ],
                                  selected: {
                                    _layout
                                  },
                                  onSelectionChanged: (v) =>
                                      setState(() => _layout = v.first))
                            ]),
                        const SizedBox(height: 12),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: _layout == 'scroll'
                              ? Column(
                                  key: const ValueKey('boards-scroll'),
                                  children: _boards
                                      .map((board) => Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 12),
                                          child: _boardCard(board)))
                                      .toList())
                              : MasonryGridView.count(
                                  key: const ValueKey('boards-grid'),
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 13,
                                  crossAxisSpacing: 13,
                                  itemCount: _boards.length,
                                  itemBuilder: (context, index) =>
                                      _boardCard(_boards[index]),
                                ),
                        ),
                      ]),
      );
}

class _VisionBoardDetailScreen extends StatefulWidget {
  const _VisionBoardDetailScreen(
      {required this.board,
      required this.onAdd,
      required this.onAddVideo,
      required this.onCaption,
      required this.onDeleteImage,
      required this.onRefresh});
  final VisionBoard board;
  final Future<void> Function() onAdd;
  final Future<void> Function() onAddVideo;
  final Future<void> Function(VisionBoardImage) onCaption;
  final Future<void> Function(VisionBoardImage) onDeleteImage;
  final VisionBoard Function() onRefresh;
  @override
  State<_VisionBoardDetailScreen> createState() =>
      _VisionBoardDetailScreenState();
}

class _VisionBoardDetailScreenState extends State<_VisionBoardDetailScreen> {
  String _mediaLayout = 'scroll';
  Offset? _fabOffset;
  @override
  Widget build(BuildContext context) {
    final board = widget.onRefresh();
    return Scaffold(
      appBar: AppBar(title: Text(board.title), actions: [
        IconButton(
            onPressed: () async {
              await widget.onAdd();
              if (mounted) setState(() {});
            },
            tooltip: 'Add photos',
            icon: const Icon(Icons.add_photo_alternate_outlined)),
        IconButton(
            onPressed: () async {
              await widget.onAddVideo();
              if (mounted) setState(() {});
            },
            tooltip: 'Add video',
            icon: const Icon(Icons.video_library_outlined)),
      ]),
      body: LayoutBuilder(
          builder: (context, constraints) => Stack(children: [
                Positioned.fill(
                    child: board.images.isEmpty
                        ? Center(
                            child: Padding(
                                padding: const EdgeInsets.all(28),
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.collections_outlined,
                                          size: 48),
                                      const SizedBox(height: 12),
                                      const Text('Start collecting images',
                                          style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 8),
                                      Text(
                                          'Choose photos that represent the things you want to bring into your life.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant)),
                                    ])))
                        : Column(children: [
                            Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(14, 10, 14, 4),
                                child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      const Text('View',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w600)),
                                      const SizedBox(width: 8),
                                      SegmentedButton<String>(
                                          segments: const [
                                            ButtonSegment(
                                                value: 'scroll',
                                                label: Text('Scroll')),
                                            ButtonSegment(
                                                value: 'grid2',
                                                label: Text('Grid 2'))
                                          ],
                                          selected: {
                                            _mediaLayout
                                          },
                                          onSelectionChanged: (v) => setState(
                                              () => _mediaLayout = v.first)),
                                    ])),
                            Expanded(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 260),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                child: _mediaLayout == 'scroll'
                                    ? ListView.separated(
                                        key: const ValueKey('media-scroll'),
                                        padding: const EdgeInsets.fromLTRB(
                                            14, 14, 14, 100),
                                        itemCount: board.images.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(height: 14),
                                        itemBuilder: (context, index) =>
                                            _mediaCard(
                                                board.images[index], context))
                                    : MasonryGridView.count(
                                        key: const ValueKey('media-grid'),
                                        padding: const EdgeInsets.fromLTRB(
                                            12, 12, 12, 100),
                                        crossAxisCount: 2,
                                        mainAxisSpacing: 10,
                                        crossAxisSpacing: 10,
                                        itemCount: board.images.length,
                                        itemBuilder: (context, index) =>
                                            _mediaCard(
                                                board.images[index], context)),
                              ),
                            ),
                          ])),
                Positioned(
                    left: _fabOffset?.dx ?? (constraints.maxWidth - 154),
                    top: _fabOffset?.dy ?? (constraints.maxHeight - 78),
                    child: GestureDetector(
                      onPanUpdate: (d) {
                        setState(() {
                          final x =
                              (_fabOffset?.dx ?? (constraints.maxWidth - 154)) +
                                  d.delta.dx;
                          final y =
                              (_fabOffset?.dy ?? (constraints.maxHeight - 78)) +
                                  d.delta.dy;
                          _fabOffset = Offset(
                              x
                                  .clamp(8.0, constraints.maxWidth - 150)
                                  .toDouble(),
                              y
                                  .clamp(8.0, constraints.maxHeight - 64)
                                  .toDouble());
                        });
                      },
                      child: FloatingActionButton.extended(
                          heroTag: 'visionBoardFloatingAddMedia',
                          onPressed: () async {
                            final choice = await showModalBottomSheet<String>(
                                context: context,
                                builder: (ctx) => SafeArea(
                                        child: Wrap(children: [
                                      ListTile(
                                          leading: const Icon(
                                              Icons.photo_library_outlined),
                                          title: const Text('Add photos'),
                                          onTap: () =>
                                              Navigator.pop(ctx, 'photo')),
                                      ListTile(
                                          leading: const Icon(
                                              Icons.video_library_outlined),
                                          title: const Text('Add a video'),
                                          onTap: () =>
                                              Navigator.pop(ctx, 'video')),
                                    ])));
                            if (choice == 'photo') await widget.onAdd();
                            if (choice == 'video') await widget.onAddVideo();
                            if (mounted) setState(() {});
                          },
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add media')),
                    )),
              ])),
    );
  }

  Widget _mediaCard(VisionBoardImage image, BuildContext context) {
    final isGallery = image.frame.startsWith('traditional_');
    final galleryColors = <String, Color>{
      'traditional_walnut': const Color(0xFF76513A),
      'traditional_wheat': const Color(0xFFC4A777),
      'traditional_brass': const Color(0xFFB08D57),
      'traditional_black': const Color(0xFF29272A),
    };
    final aestheticColors = <String, Color>{
      'rose_gold': const Color(0xFFCDA09A),
      'silver': const Color(0xFFADB7C2),
      'midnight': const Color(0xFF293A57),
      'sky': const Color(0xFF91BEC7),
      'sunset': const Color(0xFFE5A37D),
      'shadow': const Color(0xFFB9B2C4),
      'vintage': const Color(0xFFB99B72),
      'film': const Color(0xFF34313B),
      'botanical': const Color(0xFF81977D),
      'lace': const Color(0xFFC7B5D7),
      'floral_polaroid': const Color(0xFFD8B8B4),
      'botanical_sage': const Color(0xFF87977F),
      'scrapbook_rose': const Color(0xFFC89B91),
      'linen_matte': const Color(0xFFB8A88F),
    };
    final artFrame = const {
      'floral_polaroid',
      'botanical_sage',
      'scrapbook_rose',
      'linen_matte',
    }.contains(image.frame);
    final artFrameBackgrounds = <String, Color>{
      'floral_polaroid': const Color(0xFFFFF8F5),
      'botanical_sage': const Color(0xFFE7ECE3),
      'scrapbook_rose': const Color(0xFFF0DDD7),
      'linen_matte': const Color(0xFFF5F0E7),
    };
    final frameColor = galleryColors[image.frame] ??
        aestheticColors[image.frame] ??
        Theme.of(context).colorScheme.outlineVariant;
    final radius = image.frame == 'minimal' ||
            isGallery ||
            image.frame == 'midnight' ||
            image.frame == 'sky' ||
            image.frame == 'sunset'
        ? 2.0
        : image.frame == 'vintage'
            ? 8.0
            : 17.0;
    final framePadding = image.frame == 'minimal'
        ? EdgeInsets.zero
        : EdgeInsets.all(isGallery
            ? 7
            : artFrame
                ? 10
                : 5);
    return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          padding: framePadding,
          decoration: BoxDecoration(
              color: isGallery
                  ? frameColor
                  : artFrame
                      ? artFrameBackgrounds[image.frame]
                      : image.frame == 'vintage'
                          ? const Color(0xFFE8DCC8)
                          : Theme.of(context).colorScheme.surface,
              border: Border.all(
                  color: frameColor,
                  width: isGallery
                      ? 3.5
                      : image.frame == 'film' ||
                              image.frame == 'lace' ||
                              aestheticColors.containsKey(image.frame)
                          ? 2.5
                          : 1.2),
              boxShadow: image.frame == 'shadow' ||
                      image.frame == 'rose_gold' ||
                      image.frame == 'silver'
                  ? [
                      BoxShadow(
                          color: frameColor.withValues(alpha: .32),
                          blurRadius: 14,
                          spreadRadius: 1,
                          offset: const Offset(0, 6))
                    ]
                  : null),
          child: Container(
              padding: isGallery ? const EdgeInsets.all(7) : EdgeInsets.zero,
              decoration: BoxDecoration(
                  color: isGallery ? const Color(0xFFF7F3EC) : null,
                  border: isGallery
                      ? Border.all(color: const Color(0xFFD8CBB8), width: 1)
                      : null),
              child: Material(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (artFrame) _frameAdornment(image.frame, frameColor),
                        if (File(image.path).existsSync())
                          Container(
                            padding: image.frame == 'polaroid'
                                ? const EdgeInsets.all(8)
                                : EdgeInsets.zero,
                            color: image.frame == 'vintage'
                                ? const Color(0xFFE8DCC8)
                                : null,
                            child: image.mediaType == 'video'
                                ? _InlineVisionVideo(
                                    key: ValueKey(image.id),
                                    path: image.path,
                                    onOpenFullscreen: (controller, _) async {
                                      await Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              _FullScreenVisionVideo(
                                            controller: controller,
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                : GestureDetector(
                                    onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                _FullScreenVisionImage(
                                                    image: image))),
                                    child: Image.file(
                                      File(image.path),
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                          )
                        else
                          const Padding(
                              padding: EdgeInsets.all(24),
                              child: Icon(Icons.broken_image_outlined)),
                        if (image.caption.isNotEmpty)
                          Padding(
                              padding: const EdgeInsets.fromLTRB(10, 9, 10, 3),
                              child: Text(
                                image.caption,
                                style: TextStyle(
                                  fontSize: image.fontSize,
                                  height: 1.35,
                                  fontWeight: image.bold ||
                                          image.captionStyle == 'small_caps'
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? const Color(0xFFF1EDF5)
                                      : Color(image.captionColor),
                                  fontFamily:
                                      _captionFontFamily(image.captionStyle),
                                  fontStyle: image.captionStyle == 'elegant' ||
                                          image.captionStyle == 'handwritten' ||
                                          image.captionStyle == 'soft'
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                  letterSpacing:
                                      image.captionStyle == 'small_caps'
                                          ? 1.35
                                          : image.captionStyle == 'typewriter'
                                              ? .5
                                              : 0,
                                ),
                              )),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Edit caption and frame',
                                  onPressed: () async {
                                    await widget.onCaption(image);
                                    if (mounted) setState(() {});
                                  },
                                  icon: const Icon(Icons.edit_outlined,
                                      size: 18)),
                              IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: 'Remove media',
                                  onPressed: () async {
                                    await widget.onDeleteImage(image);
                                    if (mounted) setState(() {});
                                  },
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      size: 18))
                            ]),
                        if (artFrame)
                          _frameAdornment(image.frame, frameColor,
                              bottom: true),
                      ]))),
        ));
  }

  Widget _frameAdornment(String frame, Color color, {bool bottom = false}) {
    if (frame == 'scrapbook_rose' && !bottom) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Center(
          child: Transform.rotate(
            angle: -.08,
            child: Container(
              width: 58,
              height: 13,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .58),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      );
    }

    if (frame == 'linen_matte') {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Divider(color: color.withValues(alpha: .45), height: 1),
      );
    }

    if (frame == 'scrapbook_rose') {
      return Padding(
        padding: const EdgeInsets.only(top: 7, bottom: 3),
        child: Text(
          'A MOMENT TO KEEP',
          style: TextStyle(
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.8,
          ),
        ),
      );
    }

    final icon = frame == 'botanical_sage'
        ? Icons.eco_outlined
        : Icons.local_florist_outlined;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 17, color: color),
          if (frame == 'floral_polaroid')
            Text(
              bottom ? 'A LITTLE MOMENT' : 'GROW WITH INTENTION',
              style: TextStyle(
                color: color,
                fontSize: 8,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
          Icon(icon, size: 17, color: color),
        ],
      ),
    );
  }
}

String _captionFontFamily(String style) {
  switch (style) {
    case 'serif':
    case 'elegant':
    case 'classic':
      return 'serif';
    case 'handwritten':
    case 'casual':
      return 'cursive';
    case 'typewriter':
      return 'monospace';
    case 'condensed':
      return 'sans-serif-condensed';
    case 'soft':
      return 'sans-serif-light';
    case 'small_caps':
      return 'sans-serif-smallcaps';
    default:
      return 'sans-serif';
  }
}

class _InlineVisionVideo extends StatefulWidget {
  const _InlineVisionVideo({
    super.key,
    required this.path,
    required this.onOpenFullscreen,
  });

  final String path;
  final Future<void> Function(
      VideoPlayerController controller, bool initiallyMuted) onOpenFullscreen;

  @override
  State<_InlineVisionVideo> createState() => _InlineVisionVideoState();
}

class _InlineVisionVideoState extends State<_InlineVisionVideo> {
  VideoPlayerController? _controller;
  bool _loading = true;
  bool _failed = false;
  bool _muted = true;
  bool _looping = true;

  @override
  void initState() {
    super.initState();
    _createPlayer();
  }

  Future<void> _createPlayer() async {
    final controller = VideoPlayerController.file(File(widget.path));
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(_looping);
      await controller.setVolume(0);
      await controller.play();
      if (!mounted || !identical(_controller, controller)) {
        await controller.dispose();
        return;
      }
      setState(() => _loading = false);
    } catch (error) {
      await controller.dispose();
      if (!mounted) return;
      if (identical(_controller, controller)) {
        setState(() {
          _loading = false;
          _failed = true;
          _controller = null;
        });
      }
      debugPrint('Could not initialize vision-board video: $error');
    }
  }

  Future<void> _openFullscreen() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    await controller.pause();
    await widget.onOpenFullscreen(controller, _muted);
    if (mounted && identical(_controller, controller)) {
      setState(() => _muted = controller.value.volume == 0);
      await controller.play();
    }
  }

  Future<void> _togglePlayback() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      await controller.play();
    }
  }

  Future<void> _toggleMute() async {
    final controller = _controller;
    if (controller == null) return;
    final nextMuted = !_muted;
    setState(() => _muted = nextMuted);
    await controller.setVolume(nextMuted ? 0 : 1);
  }

  Future<void> _toggleLoop() async {
    final controller = _controller;
    if (controller == null) return;
    final nextLooping = !_looping;
    setState(() => _looping = nextLooping);
    await controller.setLooping(nextLooping);
  }

  @override
  void dispose() {
    final controller = _controller;
    _controller = null;
    controller?.pause();
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: Color(0xFF292432),
          child: Center(
            child: SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Colors.white,
              ),
            ),
          ),
        ),
      );
    }
    if (_failed || _controller == null) {
      return const AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: Color(0xFF292432),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.video_file_outlined,
                    color: Colors.white70, size: 30),
                SizedBox(height: 7),
                Text(
                  'Could not load this video',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final controller = _controller!;
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final aspectRatio = value.aspectRatio > 0 ? value.aspectRatio : 16 / 9;
        return AspectRatio(
          aspectRatio: aspectRatio,
          child: ColoredBox(
            color: const Color(0xFF17151D),
            child: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _togglePlayback,
                  child: VideoPlayer(controller),
                ),
                if (!value.isPlaying)
                  Center(
                    child: Material(
                      color: Colors.black45,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Play video',
                        onPressed: _togglePlayback,
                        iconSize: 38,
                        color: Colors.white,
                        icon: const Icon(Icons.play_arrow_rounded),
                      ),
                    ),
                  ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Material(
                    color: Colors.black45,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Open full screen',
                      onPressed: _openFullscreen,
                      color: Colors.white,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.fullscreen_rounded),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(5, 14, 5, 3),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black87],
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        VideoProgressIndicator(
                          controller,
                          allowScrubbing: true,
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          colors: const VideoProgressColors(
                            playedColor: Color(0xFFE5C5F4),
                            bufferedColor: Colors.white38,
                            backgroundColor: Colors.white24,
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: _togglePlayback,
                              color: Colors.white,
                              icon: Icon(
                                value.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                            ),
                            Text(
                              '${_formatVideoDuration(value.position)} / ${_formatVideoDuration(value.duration)}',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 10),
                            ),
                            const Spacer(),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: _muted ? 'Unmute' : 'Mute',
                              onPressed: _toggleMute,
                              color: Colors.white,
                              icon: Icon(
                                _muted
                                    ? Icons.volume_off_rounded
                                    : Icons.volume_up_rounded,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: _looping ? 'Looping on' : 'Looping off',
                              onPressed: _toggleLoop,
                              color: _looping
                                  ? const Color(0xFFE5C5F4)
                                  : Colors.white70,
                              icon: const Icon(Icons.repeat_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

String _formatVideoDuration(Duration duration) {
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

class _FullScreenVisionImage extends StatelessWidget {
  const _FullScreenVisionImage({required this.image});
  final VisionBoardImage image;
  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: Colors.black,
      appBar:
          AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
      body: Center(
          child: InteractiveViewer(
              minScale: 0.7,
              maxScale: 5,
              child: Image.file(File(image.path), fit: BoxFit.contain))));
}

class _FullScreenVisionVideo extends StatefulWidget {
  const _FullScreenVisionVideo({
    required this.controller,
  });

  final VideoPlayerController controller;

  @override
  State<_FullScreenVisionVideo> createState() => _FullScreenVisionVideoState();
}

class _FullScreenVisionVideoState extends State<_FullScreenVisionVideo> {
  bool get _muted => widget.controller.value.volume == 0;

  Future<void> _togglePlayback() async {
    if (widget.controller.value.isPlaying) {
      await widget.controller.pause();
    } else {
      await widget.controller.play();
    }
  }

  Future<void> _toggleMute() async {
    await widget.controller.setVolume(_muted ? 1 : 0);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: widget.controller,
            builder: (context, value, _) => AspectRatio(
              aspectRatio: value.aspectRatio,
              child: Stack(
                fit: StackFit.expand,
                alignment: Alignment.center,
                children: [
                  VideoPlayer(widget.controller),
                  if (!value.isPlaying)
                    Center(
                      child: IconButton(
                        iconSize: 64,
                        color: Colors.white,
                        onPressed: _togglePlayback,
                        icon: const Icon(Icons.play_circle_rounded),
                      ),
                    ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 12,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: value.isPlaying ? 'Pause' : 'Play',
                              onPressed: _togglePlayback,
                              color: Colors.white,
                              icon: Icon(
                                value.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                            ),
                            Expanded(
                              child: VideoProgressIndicator(
                                widget.controller,
                                allowScrubbing: true,
                                colors: const VideoProgressColors(
                                  playedColor: Color(0xFFE5C5F4),
                                  bufferedColor: Colors.white38,
                                  backgroundColor: Colors.white24,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: _muted ? 'Unmute' : 'Mute',
                              onPressed: _toggleMute,
                              color: Colors.white,
                              icon: Icon(
                                _muted
                                    ? Icons.volume_off_rounded
                                    : Icons.volume_up_rounded,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
