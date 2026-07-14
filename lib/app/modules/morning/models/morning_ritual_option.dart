class MorningRitualOption {
  const MorningRitualOption({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.longSoundId,
    required this.shortSoundId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String imageUrl;
  final String longSoundId;
  final String shortSoundId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory MorningRitualOption.fromJson(Map<String, dynamic> json) {
    final id = (json['_id'] ?? '').toString().trim();
    final name = (json['name'] ?? '').toString().trim();
    final imageUrl = (json['image'] ?? '').toString().trim();
    final longSoundId = _extractId(json['longSound']);
    final shortSoundId = _extractId(json['shortSound']);
    final createdAt = DateTime.tryParse((json['createdAt'] ?? '').toString());
    final updatedAt = DateTime.tryParse((json['updatedAt'] ?? '').toString());

    return MorningRitualOption(
      id: id,
      name: name,
      imageUrl: imageUrl,
      longSoundId: longSoundId,
      shortSoundId: shortSoundId,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static String _extractId(dynamic value) {
    if (value == null) return '';
    if (value is String) {
      final raw = value.trim();
      if (raw.isEmpty) return '';
      // Handles malformed stringified map values like:
      // "{_id: 69e9..., name: Set-Your-Intention-long}"
      final objectIdMatch = RegExp(r'[a-fA-F0-9]{24}').firstMatch(raw);
      if (objectIdMatch != null) {
        return objectIdMatch.group(0) ?? '';
      }
      return raw;
    }
    if (value is Map) {
      final id = value['_id']?.toString().trim() ?? '';
      if (id.isNotEmpty) {
        return id;
      }
    }
    return '';
  }
}
