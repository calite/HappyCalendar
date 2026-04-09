class Event {
  const Event({
    this.id,
    required this.name,
    required this.date,
    required this.repeatAnnually,
  });

  final int? id;
  final String name;
  final DateTime date;
  final bool repeatAnnually;

  Event copyWith({
    int? id,
    String? name,
    DateTime? date,
    bool? repeatAnnually,
  }) {
    return Event(
      id: id ?? this.id,
      name: name ?? this.name,
      date: date ?? this.date,
      repeatAnnually: repeatAnnually ?? this.repeatAnnually,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'date': date.toIso8601String(),
      'repeat_annually': repeatAnnually ? 1 : 0,
    };
  }

  factory Event.fromMap(Map<String, dynamic> map) {
    return Event(
      id: (map['id'] as num?)?.toInt(),
      name: map['name'] as String,
      date: DateTime.parse(map['date'] as String),
      repeatAnnually: (map['repeat_annually'] as num).toInt() == 1,
    );
  }
}
