class FirebaseConstants {
  static const String usersCollection = 'users';

  static String profileImagePath(String uid, String fileName) =>
      'users/$uid/profile/$fileName';

  static String studentIdPath(String uid, String fileName) =>
      'users/$uid/student-id/$fileName';

  static String certificatePath(String uid, String fileName) =>
      'users/$uid/certificates/$fileName';
}
