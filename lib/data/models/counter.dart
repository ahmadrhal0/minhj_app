// lib/data/models/counter.dart
class Counter {
  final int? id;
  final String name;
  final String unit;
  final int value;

  const Counter({
    this.id,
    required this.name,
    this.unit = '',
    this.value = 0,
  });

  factory Counter.fromMap(Map<String, dynamic> m) => Counter(
        id: m['id'] as int?,
        name: (m['name'] ?? '') as String,
        unit: (m['unit'] ?? '') as String,
        value: (m['value'] ?? 0) as int,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'unit': unit,
        'value': value,
      };
}