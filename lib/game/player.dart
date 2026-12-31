/// Someone at the table. Two players are the same only if their [id] matches.
class Player {
  const Player({required this.id, required this.name, this.isOut = false});

  final int id;
  final String name;

  /// Whether the player has died.
  final bool isOut;

  Player copyWith({bool? isOut}) =>
      Player(id: id, name: name, isOut: isOut ?? this.isOut);

  @override
  bool operator ==(Object other) => other is Player && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
