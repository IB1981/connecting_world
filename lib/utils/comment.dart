class Comment {
  final String id;
  final String listingId;
  final String firstName;
  final String lastName;
  final String content;
  final DateTime createdAt;

  Comment({
    required this.id,
    required this.listingId,
    required this.firstName,
    required this.lastName,
    required this.content,
    required this.createdAt,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id'] ?? '',
      listingId: json['listing_id'] ?? '',
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      content: json['content'] ?? '',
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
