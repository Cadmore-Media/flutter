# Getting started

[Back to the overview](../README.md)

## If you are new to Flutter

| Word | Meaning |
|---|---|
| **Package** | A folder of code that an app depends on. `cadmore_player` is one |
| **Plugin** | A package that also has Android or iOS code. `cadmore_player` has a little Android code |
| `pubspec.yaml` | The file in your app that lists its packages |
| `flutter pub get` | Fetches the packages listed there |
| **Widget** | A piece of the screen. `CadmorePlayer` is a widget |

There is nothing to download and unpack, and no `.jar`, `.aar` or framework to add. You add a few
lines to `pubspec.yaml`, and Flutter fetches the source and builds it with your app.

## What you need

- Flutter 3.50.4 or later (`flutter --version`). Run `flutter doctor` to check your setup.
- For Android: Android Studio with an SDK and an emulator, or a phone.
- A Cadmore media item, and the **`src` address from its embed code**.

Starting from nothing:

```
flutter create my_app
cd my_app
```

## 1. Add the package

**From Git** (usual). You need Git installed. The repository is public, so you do not need a
GitHub account:

```yaml
dependencies:
  cadmore_player:
    git:
      url: https://github.com/Cadmore-Media/flutter.git
      path: cadmore_player
      ref: v0.1.0
```

`ref:` keeps your app on one version. To upgrade, change it to a newer tag from the
[releases page](https://github.com/Cadmore-Media/flutter/releases).

**From a folder** (if you cannot use Git). Download the source zip from the
[releases page](https://github.com/Cadmore-Media/flutter/releases) and unzip it next to your app:

```yaml
dependencies:
  cadmore_player:
    path: ../flutter-0.1.0/cadmore_player
```

Then:

```
flutter pub get
```

Indentation matters in `pubspec.yaml`: `cadmore_player` sits two spaces in, under `dependencies:`.

## 2. Allow internet access (Android)

In `android/app/src/main/AndroidManifest.xml`, above `<application`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

Debug builds work without this line. Release builds do not.

## 3. Show a player

Replace `lib/main.dart` with:

<!-- compile: basic -->
```dart
import 'package:cadmore_player/cadmore_player.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp(home: VideoScreen()));

class VideoScreen extends StatelessWidget {
  const VideoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My video')),
      body: SafeArea(
        child: CadmorePlayer(
          url: Uri.parse('https://play.cadmore.media/Player/YOUR-MEDIA-ID'),
        ),
      ),
    );
  }
}
```

`material_ui` is where Flutter's Material widgets now live, and new projects already list it. If
yours does not, run `flutter pub add material_ui`, or keep your existing
`package:flutter/material.dart` import: the player works with either.

Put your own embed `src` in place of the address. If it has a query string (`?...`), keep it.

```
flutter run
```

A new project has a `test/widget_test.dart` for the screen you just replaced. Delete it, or your
editor reports an error there.

The first Android build takes several minutes. Later ones are quick.

## 4. Where the address comes from

An embed code looks something like this. Copy what is inside `src="..."`, and nothing else:

```html
<iframe src="https://play.cadmore.media/Player/0000-example" ...></iframe>
```

Do not copy the `<script>` or `<iframe>` tags into your app. The package does that part.

## 5. Optional: picture in picture (Android)

See [How to: picture in picture](how-to.md#picture-in-picture).

## iOS

Nothing extra is expected for an `https` player. iOS has been tried on an iPhone simulator only,
**not on a real iPhone**.

## Next

[How it works](how-it-works.md) · [How to](how-to.md) · [Examples](examples.md)
