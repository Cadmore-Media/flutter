# cadmore_player

The Cadmore Media Player for Flutter apps: video and audio with captions, transcripts and the rest
of the Player, shown in a web view. Your app gets every Player event and can control playback.

| | |
|---|---|
| Android 7 and later | Tested on an emulator |
| iOS | Tried on an iPhone simulator only, **not yet on a real iPhone**. No picture in picture |
| Web and desktop | Not supported |

```dart
CadmorePlayer(url: Uri.parse('<the src of your embed code>'))
```

## Documentation

| Read | When |
|---|---|
| [Getting started](doc/getting-started.md) | You are adding the player to an app, or are new to Flutter |
| [How it works](doc/how-it-works.md) | You want the picture before the code |
| [How to](doc/how-to.md) | Analytics, your own controls, resume, picture in picture and more |
| [Examples](doc/examples.md) | Complete apps to copy |
| [Reference](doc/reference.md) | Every option, event and command |
| [FAQ and troubleshooting](doc/faq.md) | Something is not doing what you expected |

`example/` is a test app: paste a player address, watch the events and try the commands.

## Terms

Copyright 2026 Cadmore Media. Licensed under the [Apache License 2.0](LICENSE).

The license covers the code and documentation in this repository. It does not cover the Cadmore
Media Player itself or Cadmore's hosting services, and it gives no right to use Cadmore's name or
trademarks.
