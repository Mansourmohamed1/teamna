import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/features/auth/domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.uid,
    required super.fullName,
    required super.email,
    super.bio,
    super.profileImage,
    super.phoneNumber,
    super.location,
    super.trainingSource,
    super.discipline,
    super.graduationStatus,
    super.skills,
    super.links,
    super.cvUrl,
    super.cvParsedData,
    super.certificateUrls,
    super.profileCompleted,
  });

  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return UserModel(
      uid: doc.id,
      fullName: data['fullName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      bio: data['bio'] as String? ?? '',
      profileImage: data['profileImage'] as String?,
      phoneNumber: data['phoneNumber'] as String?,
      location: data['location'] as String?,
      trainingSource: data['trainingSource'] as String? ?? '',
      discipline: data['discipline'] as String? ?? '',
      graduationStatus: data['graduationStatus'] as String? ?? '',
      skills: List<String>.from(data['skills'] ?? const []),
      links: Map<String, dynamic>.from(data['links'] ?? const {}),
      cvUrl: data['cvUrl'] as String?,
      cvParsedData: data['cvParsedData'] != null
          ? Map<String, dynamic>.from(data['cvParsedData'])
          : null,
      certificateUrls: List<String>.from(data['certificateUrls'] ?? const []),
      profileCompleted: data['profileCompleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toInitialFirestoreMap() {
    return {
      'fullName': fullName,
      'email': email,
      'bio': bio,
      'profileImage': profileImage,
      'phoneNumber': phoneNumber,
      'location': location,
      'trainingSource': trainingSource,
      'discipline': discipline,
      'graduationStatus': graduationStatus,
      'skills': skills,
      'links': links,
      'cvUrl': cvUrl,
      'cvParsedData': cvParsedData,
      'certificateUrls': certificateUrls,
      'profileCompleted': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
