import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String uid;
  final String fullName;
  final String email;
  final String bio;
  final String? profileImage;
  final String? phoneNumber;
  final String? location;
  final String trainingSource;
  final String discipline;
  final String graduationStatus;
  final List<String> skills;
  final Map<String, dynamic> links;
  final String? cvUrl;
  final Map<String, dynamic>? cvParsedData;
  final List<String> certificateUrls;
  final bool profileCompleted;

  const UserEntity({
    required this.uid,
    required this.fullName,
    required this.email,
    this.bio = '',
    this.profileImage,
    this.phoneNumber,
    this.location,
    this.trainingSource = '',
    this.discipline = '',
    this.graduationStatus = '',
    this.skills = const [],
    this.links = const {},
    this.cvUrl,
    this.cvParsedData,
    this.certificateUrls = const [],
    this.profileCompleted = false,
  });

  @override
  List<Object?> get props => [
        uid,
        fullName,
        email,
        bio,
        profileImage,
        phoneNumber,
        location,
        trainingSource,
        discipline,
        graduationStatus,
        skills,
        links,
        cvUrl,
        cvParsedData,
        certificateUrls,
        profileCompleted,
      ];
}