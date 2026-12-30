# FAQ and troubleshooting

[Back to the overview](../README.md)

## Questions

**What exactly do I receive?** Source code: a Flutter package folder. You point `pubspec.yaml` at
it. See [Getting started](getting-started.md#1-add-the-package).

**Do I need to know JavaScript or add the Player's script tag?** No.

**Is this a native player?** No. It is the web Player in a web view, so it looks and behaves as it
does on a website, and Player improvements arrive without you updating your app.

**Do Cadmore's analytics still work?** The Player records them itself. The events are for yours.

**Does it work offline?** No.

**Does it work with secured media?** Use the embed `src` exactly as you were given it. Secured media
has not been tested in an app.

**Live events and galleries?** Not covered. This shows one media item.

**Can I have two players on a screen?** Nothing prevents it, but it has not been tested.

**Can I restyle the player?** Its appearance is set on the media in Cadmore, not in your app.

## Troubleshooting

| What you see | Likely cause |
|---|---|
| `Because my_app depends on cadmore_player ... version solving failed` | Your Flutter is older than 3.50.4. Run `flutter upgrade` |
| `flutter pub get` cannot reach the repository | Git is not installed, or your network blocks `github.com` |
| Blank in a release build, fine in debug | The `INTERNET` permission is missing from the main manifest |
| "Media Not Found" | The address is wrong, or was not the `src` of an embed code |
| `RenderBox was not laid out` or unbounded height | The player is in a scrolling list without a height |
| An error about no `Overlay` or `Navigator` | The player must be inside a `MaterialApp` or `CupertinoApp` |
| The app never floats | `supportsPictureInPicture` is missing, it is not Android 8+, nothing was playing, or an ad was running |
| The video restarts when the app floats | The player moved in the widget tree. Give its slot a `key` ([how](how-to.md#picture-in-picture)) |
| No events | Listen in `initState`, and pass the same controller to the widget |
| A question throws `TimeoutException` | The Player did not answer within five seconds |
| `toggleFullScreen()` does nothing on Android | The web view wants a tap. Use the Player's button. (It worked on an iPhone simulator) |
| Sound continues on another screen | Pause before you navigate |

## Looking inside the web view

In a debug build on Android, open `chrome://inspect` in Chrome on your computer to see the Player's
page and its console.

## Asking Cadmore for help

Send: the media's address, the phone and Android or iOS version, `flutter --version`, what you did,
what happened, and any lines from `flutter run`.
