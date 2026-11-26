import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/profile_details.dart';
import '../../models/user_profile.dart';

/// Інтерфейс репозиторію профілю користувача (документ users/{uid}).
abstract class ProfileRepository {
  Future<ProfileDetails?> fetchDetails(String userId);

  Future<void> saveDetails(String userId, ProfileDetails details);

  /// Синхронізує дані облікового запису (ім'я, email, фото) з Firestore.
  Future<void> syncAccount(UserProfile user);
}

class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _document(String userId) =>
      _db.collection('users').doc(userId);

  @override
  Future<ProfileDetails?> fetchDetails(String userId) async {
    final snapshot = await _document(userId).get();
    final data = snapshot.data();
    return data == null ? null : ProfileDetails.fromMap(data);
  }

  @override
  Future<void> saveDetails(String userId, ProfileDetails details) {
    // merge: true — оновлюються лише ці поля, інші залишаються.
    return _document(userId).set(
      {...details.toMap(), 'updatedAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> syncAccount(UserProfile user) {
    return _document(user.uid).set({
      'fullName': user.fullName,
      'email': user.email,
      'photoUrl': user.photoUrl,
      'lastSyncAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
