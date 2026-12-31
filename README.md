# Witch Hunt

A moderator companion for the card game Salem 1692. It reads the Dawn and Night
instructions aloud, records who the witches and the Constable pick, and times
the confessions, so nobody has to sit out to run the game.

You need the card game to play. This is a fan project and isn't affiliated with
Facade Games.

**Play:** https://brax10ward.github.io/witch_hunt_flutter/

## Working on it

The Flutter version is in `.flutter-version`.

```sh
flutter pub get
flutter run -d chrome     # try it
flutter test              # run the tests
tool/build_web.sh         # build the web app, with offline support, into build/web
```

Changes pushed to `main` are tested and published by `.github/workflows/web.yml`.
