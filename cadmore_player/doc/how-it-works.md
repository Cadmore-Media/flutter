# How it works

[Back to the overview](../README.md)

## The layers

The player is the same Cadmore Player that runs on websites. The package puts it in a web view and
passes messages both ways.

```mermaid
flowchart TB
    subgraph app["Your Flutter app"]
        code["Your code"]
        widget["CadmorePlayer widget"]
        ctl["CadmorePlayerController"]
    end
    subgraph web["Web view"]
        page["A small page the package builds"]
        player["Cadmore Player, in an iframe"]
    end
    server["Cadmore servers"]

    code --> widget
    code <--> ctl
    ctl <--> page
    widget --> page
    page <-->|messages| player
    player <--> server
```

You write only "Your code". The Player plays the media, records Cadmore's own analytics, and decides
its own layout for the space you give it.

## Loading, commands and events

```mermaid
sequenceDiagram
    participant A as Your app
    participant C as Controller
    participant P as Player

    A->>C: events.listen(...)
    A->>C: play()
    Note over C: Not ready yet, so it is held
    P-->>A: playerStarted, playerLoading, loaded
    P-->>C: playerLoaded
    C->>P: play (the held command)
    P-->>A: playStart, playing
    P-->>A: playerTimeUpdate (many)
    A->>C: currentTime()
    C->>P: currenttime
    P-->>C: currentTime
    C-->>A: Duration
    P-->>A: playerEnded
```

Three things follow from this:

- **Listen early** (in `initState`), or you miss the first events.
- **Commands can be given at once.** They wait until the Player is ready.
- **Questions are asynchronous.** `await` them.

## With a pre-roll ad

If the media has an ad, events arrive in this order. It matters if you count plays.

```mermaid
sequenceDiagram
    participant A as Your app
    participant P as Player
    A->>P: viewer presses play
    P-->>A: playStart
    P-->>A: playEnd (the ad begins)
    Note over P: Ad. isPlaying() is false
    P-->>A: playResumes, playing (the media begins)
```

## Picture in picture

Android's web view has none, so the whole app shrinks into a floating window.

```mermaid
stateDiagram-v2
    Full: App on screen
    Floating: Floating window
    Gone: Window closed, media paused
    Full --> Floating: leave the app while playing
    Full --> Floating: viewer presses Picture in picture
    Floating --> Full: expand
    Floating --> Gone: close
    Gone --> Full: open the app again
```
