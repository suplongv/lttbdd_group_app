import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final DateTime createdAt;

  AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    required this.createdAt,
  });

  AppUser copyWith({
    String? displayName,
    String? photoUrl,
  }) {
    return AppUser(
      uid: uid,
      email: email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap({
    bool? initialized,
    bool useServerTimestamp = false,
    bool includeCreatedAt = true,
  }) {
    final safeName = displayName.trim().isEmpty ? 'Người dùng' : displayName.trim();
    final map = <String, dynamic>{
      'email': email,
      'displayName': safeName,
      'photoUrl': photoUrl,
      'updatedAt': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(DateTime.now()),
    };
    if (includeCreatedAt) {
      map['createdAt'] = Timestamp.fromDate(createdAt);
    }
    if (initialized != null) {
      map['initialized'] = initialized;
    }
    return map;
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    final createdRaw = map['createdAt'];
    DateTime parsedCreatedAt = DateTime.now();
    if (createdRaw is Timestamp) {
      parsedCreatedAt = createdRaw.toDate();
    } else if (createdRaw is DateTime) {
      parsedCreatedAt = createdRaw;
    } else if (createdRaw is String) {
      parsedCreatedAt = DateTime.tryParse(createdRaw) ?? DateTime.now();
    }

    return AppUser(
      uid: uid,
      email: map['email'] as String? ?? '',
      displayName: map['displayName'] as String? ?? 'Người dùng',
      photoUrl: map['photoUrl'] as String?,
      createdAt: parsedCreatedAt,
    );
  }
}
