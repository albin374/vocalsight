class User {
  final int id;
  final String username;
  final String phoneNumber;
  // Removed biometricEnabled field

  User({
    required this.id,
    required this.username,
    required this.phoneNumber,
    // Removed biometricEnabled parameter
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      username: json['username'],
      phoneNumber: json['phone_number'],
      // Removed biometricEnabled from factory constructor
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'phone_number': phoneNumber,
      // Removed biometric_enabled from toJson method
    };
  }
}