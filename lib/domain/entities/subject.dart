class Subject {
  final String id;
  final String name;

  Subject({required this.id, required this.name});

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory Subject.fromJson(Map<String, dynamic> json) {
    return Subject(id: json['id'] as String, name: json['name'] as String);
  }
}
