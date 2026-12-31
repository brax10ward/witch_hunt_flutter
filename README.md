# Witch Hunt

A moderator companion for the card game Salem 1692. It narrates the Dawn and
the Night, records who the Witches and the Constable pick, and times the
confessions, so nobody has to sit out to run the game.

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

| Folder | What's in it |
|---|---|
| `lib/game` | The state of the game, and saving it |
| `lib/look` | Colours, paper, cards, pictures and buttons |
| `lib/narration` | The narrator and the lines he says |
| `lib/screens` | The pages |
| `design` | The scripts that draw the art and textures in `assets` |

## Credits

- The art and textures are original, and are drawn by the scripts in `design`.
- The type is [IM Fell](https://iginomarini.com/fell/) by Igino Marini, under
  the SIL Open Font License (`assets/fonts/OFL.txt`).
- The narrator is a synthetic voice made with
  [Qwen3-TTS](https://github.com/QwenLM/Qwen3-TTS).
