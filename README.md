# Witch Hunt

A moderator companion for the card game Salem 1692. It narrates the Dawn and
the Night, records who the Witches and the Constable pick, and times the
confessions, so nobody has to sit out to run the game.

One phone can run the whole game. Or everyone can join on their own phone, and
all of them stay in sync.

You need the card game to play. This is a fan project and isn't affiliated with
Facade Games.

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
| `lib/device` | Wind, and keeping the screen on |
| `lib/game` | The state of the game, and saving it |
| `lib/look` | Colours, paper, cards, pictures and buttons |
| `lib/narration` | The narrator and the lines he says |
| `lib/net` | The connection between phones |
| `lib/pages` | What every phone at the table shows |
| `lib/screens` | The pages that only one phone shows |
| `lib/table` | The flow of the game, for the host and for guests |
| `server` | The service that keeps phones in sync, on Cloudflare Workers |
| `design` | The scripts that draw the art and textures in `assets` |

## Phones in sync

The phone that opens a table runs the game, tells the story and decides what's
allowed. `server/worker.js` only passes messages: what the host shows goes to
every guest, and what a guest taps goes to the host. Guests are never sent the
victim's name before the Kill card is turned over.

To try it on one computer, with Node 22 and the `ws` package:

```sh
tool/build_web.sh
node server/dev.mjs 8787 build/web    # then open http://localhost:8787
node server/test.mjs 8787             # tests the service
```

`server/deploy.py` publishes the app and the service together.

## Credits

- The art and textures are original, and are drawn by the scripts in `design`.
- The type is [IM Fell](https://iginomarini.com/fell/) by Igino Marini, under
  the SIL Open Font License (`assets/fonts/OFL.txt`).
- The narrator is a synthetic voice made with
  [Qwen3-TTS](https://github.com/QwenLM/Qwen3-TTS).
