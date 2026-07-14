class UserMe {
  const UserMe({
    required this.id,
    required this.name,
    required this.email,
    this.profileImageUrl,
  });

  final String id;
  final String name;
  final String email;
  final String? profileImageUrl;

  static String _pickString(Map<String, dynamic> json, List<String> keys) {
    for (final k in keys) {
      final v = json[k];
      if (v == null) continue;
      final s = v.toString().trim();
      if (s.isNotEmpty) return s;
    }
    return '';
  }

  static String? _optionalUrl(Map<String, dynamic> json) {
    final nested = json['profileUrl'] ?? json['profile_url'];
    if (nested is Map) {
      final raw = Map<String, dynamic>.from(
        nested.map((k, v) => MapEntry(k.toString(), v)),
      );
      final u = _pickString(raw, ['url', 'URL', 'href']);
      if (u.isNotEmpty &&
          (u.startsWith('http://') || u.startsWith('https://'))) {
        return u;
      }
    }

    final s = _pickString(json, [
      'image',
      'profileImage',
      'profile_image',
      'avatar',
      'photo',
      'picture',
    ]);
    if (s.isEmpty) return null;
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    return s;
  }

  factory UserMe.fromJson(Map<String, dynamic> json) {
    return UserMe(
      id: _pickString(json, ['_id', 'id']),
      name: _pickString(json, [
        'name',
        'Name',
        'fullName',
        'full_name',
        'displayName',
        'display_name',
        'firstName',
        'first_name',
        'username',
        'userName',
        'user_name',
      ]),
      email: _pickString(json, ['email', 'Email', 'userEmail', 'user_email']),
      profileImageUrl: _optionalUrl(json),
    );
  }
}
