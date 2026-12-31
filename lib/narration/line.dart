/// Everything the narrator says. Each line has a recording in assets/voice,
/// and its words are what the phone's own voice reads if that can't be played.
enum Line {
  closeEyes('close_eyes', 'All players, close your eyes.'),
  giveBlackCat(
    'give_black_cat',
    'Witches, please open your eyes, and tap on any player to give the Black Cat. You may tap on yourself.',
  ),
  witchesClose('witches_close', 'Witches, close your eyes.'),
  openEyes('open_eyes', 'Everyone, open your eyes.'),
  chooseVictim(
    'choose_victim',
    'If you have a Witch card, or ever had one, open your eyes, and tap any player to kill. You may choose yourself.',
  ),
  constableOpen(
    'constable_open',
    'Constable, open your eyes, and tap any player to save. You may not save yourself.',
  ),
  constableClose('constable_close', 'Constable, close your eyes.'),
  confess(
    'confess',
    'Everyone, open your eyes. Confess, before the timer runs out!',
  );

  const Line(this._file, this.words);

  final String _file;
  final String words;

  String get asset => 'assets/voice/$_file.mp3';
}
