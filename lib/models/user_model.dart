class UserModel {
  const UserModel({this.id, this.name, this.email, this.rawData = const {}});

  final String? id;
  final String? name;
  final String? email;
  final Map<String, dynamic> rawData;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? json['_id'])?.toString(),
      name: json['name']?.toString(),
      email: json['email']?.toString(),
      rawData: json,
    );
  }
}
