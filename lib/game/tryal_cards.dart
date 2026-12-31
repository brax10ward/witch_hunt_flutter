/// The Tryal cards to shuffle for a game, from the setup table in the rulebook
/// (3rd edition).
class TryalCards {
  const TryalCards._(this.players, this.notWitch, this.witch);

  final int players;
  final int notWitch;
  final int witch;
  int get constable => 1;

  int get perPlayer => (notWitch + witch + constable) ~/ players;

  static const List<TryalCards> all = [
    TryalCards._(4, 18, 1),
    TryalCards._(5, 23, 1),
    TryalCards._(6, 27, 2),
    TryalCards._(7, 32, 2),
    TryalCards._(8, 29, 2),
    TryalCards._(9, 33, 2),
    TryalCards._(10, 27, 2),
    TryalCards._(11, 30, 2),
    TryalCards._(12, 33, 2),
  ];
}
