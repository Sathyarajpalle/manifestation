class VisionBoardImage {
  const VisionBoardImage({required this.id, required this.path, this.caption = '', this.frame = 'traditional_walnut', this.captionStyle = 'serif', this.fontSize = 14, this.bold = false, this.captionColor = 0xFF393442, this.mediaType = 'image'});
  final String id;
  final String path;
  final String caption;
  final String frame;
  final String captionStyle;
  final double fontSize;
  final bool bold;
  final int captionColor;
  final String mediaType;

  VisionBoardImage copyWith({String? caption, String? frame, String? captionStyle, double? fontSize, bool? bold, int? captionColor}) => VisionBoardImage(
    id: id, path: path, caption: caption ?? this.caption, frame: frame ?? this.frame,
    captionStyle: captionStyle ?? this.captionStyle, fontSize: fontSize ?? this.fontSize,
    bold: bold ?? this.bold, captionColor: captionColor ?? this.captionColor, mediaType: mediaType);
  Map<String, Object?> toJson() => {'id': id, 'path': path, 'caption': caption, 'frame': frame, 'captionStyle': captionStyle, 'fontSize': fontSize, 'bold': bold, 'captionColor': captionColor, 'mediaType': mediaType};
  factory VisionBoardImage.fromJson(Map<String, dynamic> json) => VisionBoardImage(
    id: json['id'] as String, path: json['path'] as String, caption: json['caption'] as String? ?? '',
    frame: json['frame'] as String? ?? 'traditional_walnut', captionStyle: json['captionStyle'] as String? ?? 'serif',
    fontSize: (json['fontSize'] as num?)?.toDouble() ?? 14, bold: json['bold'] as bool? ?? false,
    captionColor: json['captionColor'] as int? ?? 0xFF393442, mediaType: json['mediaType'] as String? ?? 'image');
}

class VisionBoard {
  const VisionBoard({required this.id, required this.title, required this.createdAt, this.images = const [], this.coverImagePath});
  final String id;
  final String title;
  final DateTime createdAt;
  final List<VisionBoardImage> images;
  /// Optional user-selected cover. When absent, the first available image is used.
  final String? coverImagePath;
  String? get effectiveCoverPath {
    if (coverImagePath != null && coverImagePath!.isNotEmpty) return coverImagePath;
    return images.isEmpty ? null : images.first.path;
  }
  VisionBoard copyWith({String? title, List<VisionBoardImage>? images, String? coverImagePath, bool clearCover = false}) => VisionBoard(
    id: id, title: title ?? this.title, createdAt: createdAt, images: images ?? this.images,
    coverImagePath: clearCover ? null : coverImagePath ?? this.coverImagePath);
  Map<String, Object?> toJson() => {'id': id, 'title': title, 'createdAt': createdAt.toIso8601String(), 'images': images.map((image) => image.toJson()).toList(), 'coverImagePath': coverImagePath};
  factory VisionBoard.fromJson(Map<String, dynamic> json) => VisionBoard(
    id: json['id'] as String, title: json['title'] as String, createdAt: DateTime.parse(json['createdAt'] as String),
    images: (json['images'] as List<dynamic>? ?? []).map((item) => VisionBoardImage.fromJson(item as Map<String, dynamic>)).toList(),
    coverImagePath: json['coverImagePath'] as String?);
}
