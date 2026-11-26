/// Додаткові дані профілю, яких немає у Firebase Authentication.
/// Зберігаються в документі users/{uid} у Cloud Firestore.
class ProfileDetails {
  const ProfileDetails({this.phone = '', this.language = 'Українська'});

  final String phone;
  final String language;

  Map<String, dynamic> toMap() => {'phone': phone, 'language': language};

  factory ProfileDetails.fromMap(Map<String, dynamic> map) {
    return ProfileDetails(
      phone: map['phone'] as String? ?? '',
      language: map['language'] as String? ?? 'Українська',
    );
  }
}
