# Reference

[Back to the overview](../README.md)

## Options

| `CadmorePlayer` | |
|---|---|
| `url` | The media's player address |
| `controller` | Sends commands, carries events |
| `onEvent` | Every event, if you do not need a controller |
| `onError` | The page could not be loaded |
| `start`, `end` | Play only this part (`Duration`) |
| `cue` | Where to begin (`Duration`) |
| `pictureInPicture` | `true` unless you turn it off |

## Events

`player.events` is a stream of `CadmorePlayerEvent`. The names are those of the Player's
JavaScript events, so analytics written for a website carry over.

Every event has `method` (its name), `id` (Cadmore media id), `altId` (your own id), `title`,
`key` (the frame's id) and `data` (all of the message's properties). The first events have an
empty `key`.

| `method` | `data` | When |
|---|---|---|
| `playerStarted` | | The page has started loading |
| `playerLoading` | | The Player is being built |
| `player_keyed` | | The frame has its id |
| `loaded` | | The media's data has loaded |
| `playerLoaded` | | **Ready.** Sent once |
| `playStart` | | First play |
| `playResumes` | | Play after a pause |
| `playing` | | The video element is playing; may repeat |
| `playEnd` | | Stopped, including every pause |
| `playerEnded` | | Played to the end |
| `playerTimeUpdate` | `time` (seconds) | About every 200 ms of play |
| `percent_watched` | `percent` | At intervals; counts what was watched, not the position |
| `playUntilTimeUpdate` | `time` | During `playUntil` |
| `playedUntil` | | `playUntil` reached its end |
| `speedChange` | `speed` | Speed changed |
| `hotspot` | `hotspotkey`, `top`, `left`, `right`, `bottom` | The viewer drew a box |
| `clickButton` | | The viewer pressed the on-video button |

Replies to questions (`currentTime`, `playState` and so on) are events too. An event added to the
Player later reaches your app without a new version of this package.

## Commands

| Controller | Player message | |
|---|---|---|
| `play()`, `pause()`, `stop()` | `play`, `pause`, `stop` | `play` is ignored during an ad |
| `startAt(seconds)` | `startAt` | Play from this time |
| `playSegment(start, end)` | `playSegment` | Play a part, then stop |
| `playUntil(start, end)` | `playuntil` | The same, with progress events |
| `mute()`, `unmute()`, `toggleMute()` | `mute`, `toggleMute` | `mute` shows the viewer a message |
| `setVolume(0.0 to 1.0)` | `setVolume` | Phones may ignore it |
| `setSpeed(1.5)` | `setPlayspeed` | |
| `toggleCaptions()` | `toggleCC` | |
| `toggleFullScreen()` | `fullScreen` | With the transcript. **Does nothing on Android (needs a tap).** Worked on an iPhone simulator |
| `toggleFullScreenVideoOnly()` | `fullScreenVideoOnly` | Video only. **Does nothing on Android.** Not tried on iOS |
| `collapseTranscript()` | `collapseTranscript` | |
| `changeLanguage('es', 'Spanish')` | `changeLanguage` | |
| `hotspot(key)` | `hotspot` | |
| `focus()` | `focus` | |
| `send(method, parameters)` | any | For messages not listed |

Questions return a `Future`, and throw `TimeoutException` if there is no answer in five seconds:

| Controller | Returns |
|---|---|
| `currentTime()` | `Duration`, as the viewer sees it |
| `currentRealTime()` | `Duration` in the video file, including trimmed parts |
| `isPlaying()`, `isMuted()`, `areCaptionsOn()`, `isFullScreen()` | `bool` |

Commands given before the Player is ready are held and sent when it is. `await player.ready` if
you need to know.

## Other types

| | |
|---|---|
| `player.ready`, `player.isReady` | Whether the Player will act on commands yet |
| `player.dispose()` | Call it when your screen goes away |
| `CadmorePictureInPicture.floating` | `true` while the app is in the floating window |

`changeLanguage`, `collapseTranscript`, `hotspot` and `focus` are passed to the Player but have not
been checked from an app.
