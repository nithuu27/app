class AuthUser {
  const AuthUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.familyName = '',
    required this.emailVerified,
    required this.createdAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final String familyName;
  final bool emailVerified;
  final DateTime createdAt;

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return email.isNotEmpty ? email[0].toUpperCase() : 'M';
    }
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  AuthUser copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? familyName,
    bool? emailVerified,
    DateTime? createdAt,
  }) {
    return AuthUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      familyName: familyName ?? this.familyName,
      emailVerified: emailVerified ?? this.emailVerified,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'familyName': familyName,
        'emailVerified': emailVerified,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      uid: json['uid'] as String? ?? '',
      email: json['email'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      familyName: json['familyName'] as String? ?? '',
      emailVerified: json['emailVerified'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }
}
