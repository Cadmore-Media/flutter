part of 'player.dart';

/// Sends commands to a [CadmorePlayer] and carries its events.
///
/// Commands given before the Player is ready are held and sent when it is.
/// Make one controller for each player, and [dispose] of it with your screen.
class CadmorePlayerController {
  final _events = StreamController<CadmorePlayerEvent>.broadcast();
  final _waiting = <String, List<Completer<CadmorePlayerEvent>>>{};
  final _held = <String>[];
  void Function(String json)? _send;
  Completer<void> _ready = Completer<void>();

  /// Everything the Player says.
  Stream<CadmorePlayerEvent> get events => _events.stream;

  /// Completes when the Player has loaded and will act on commands.
  Future<void> get ready => _ready.future;

  bool get isReady => _ready.isCompleted;

  /// Sends any message the Player understands. The methods below cover the
  /// documented ones.
  void send(String method, [Map<String, Object?> parameters = const {}]) {
    final json = jsonEncode({'method': method, ...parameters});
    if (isReady && _send != null) {
      _send!(json);
    } else {
      _held.add(json);
    }
  }

  void play() => send('play');
  void pause() => send('pause');

  /// The same as [pause].
  void stop() => send('stop');

  /// Plays from this many seconds into the video.
  void startAt(int seconds) => send('startAt', {'startSeconds': seconds});

  /// Plays from [start] and stops at [end].
  void playSegment(Duration start, Duration end) =>
      send('playSegment', _span(start, end));

  /// Like [playSegment], reporting `playUntilTimeUpdate` as it goes and
  /// `playedUntil` at the end.
  void playUntil(Duration start, Duration end) =>
      send('playuntil', _span(start, end));

  Map<String, Object?> _span(Duration start, Duration end) => {
    'startTime': formatTimestamp(start),
    'endTime': formatTimestamp(end),
  };

  /// Mutes, and shows the viewer the Player's "muted" message.
  void mute() => send('mute');

  Future<void> unmute() async {
    if (await isMuted()) toggleMute();
  }

  void toggleMute() => send('toggleMute');

  /// From 0.0 to 1.0. Phones that leave volume to the buttons ignore it.
  void setVolume(double volume) => send('setVolume', {'volume': volume});

  void setSpeed(double speed) => send('setPlayspeed', {'speed': speed});
  void toggleCaptions() => send('toggleCC');
  void toggleFullScreen() => send('fullScreen');
  void toggleFullScreenVideoOnly() => send('fullScreenVideoOnly');
  void collapseTranscript() => send('collapseTranscript');

  void changeLanguage(String code, String name) =>
      send('changeLanguage', {'code': code, 'name': name});

  /// Lets the viewer draw a box on the video; a `hotspot` event follows.
  void hotspot(String hotspotKey) =>
      send('hotspot', {'hotspotkey': hotspotKey});

  /// Moves keyboard focus to the Player's play button.
  void focus() => send('focus');

  /// The time as the viewer sees it (trimmed sections not counted).
  Future<Duration> currentTime() => _time('currenttime', 'currentTime');

  /// The time in the video file itself.
  Future<Duration> currentRealTime() =>
      _time('currentrealtime', 'currentRealTime');

  Future<bool> isPlaying() => _status('playState');
  Future<bool> isMuted() => _status('muteStatus');
  Future<bool> areCaptionsOn() => _status('ccStatus');
  Future<bool> isFullScreen() => _status('fullScreenStatus');

  Future<Duration> _time(String ask, String reply) async {
    final event = await _ask(ask, reply);
    final time = parseTimestamp('${event.data['time']}');
    if (time == null) {
      throw FormatException('Not a time: ${event.data['time']}');
    }
    return time;
  }

  Future<bool> _status(String method) async {
    final event = await _ask(method, method);
    return '${event.data['status']}' == 'true';
  }

  /// Throws a [TimeoutException] if the Player does not answer.
  Future<CadmorePlayerEvent> _ask(String method, String reply) async {
    await ready;
    final answer = Completer<CadmorePlayerEvent>();
    final queue = _waiting.putIfAbsent(reply, () => [])..add(answer);
    send(method);
    return answer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        queue.remove(answer);
        throw TimeoutException('The Player did not answer "$method".');
      },
    );
  }

  // A page is loading, which [send] will reach.
  void _attach(void Function(String json) send) {
    _send = send;
    if (_ready.isCompleted) _ready = Completer<void>();
  }

  void _detach() {
    _send = null;
    if (_ready.isCompleted) _ready = Completer<void>();
  }

  void _receive(CadmorePlayerEvent event) {
    if (_events.isClosed) return;
    if (event.method == 'playerLoaded' && !_ready.isCompleted) {
      _ready.complete();
      _held.forEach(_send ?? (_) {});
      _held.clear();
    }
    final queue = _waiting[event.method];
    if (queue != null && queue.isNotEmpty) queue.removeAt(0).complete(event);
    _events.add(event);
  }

  /// Stands in for the Player in tests.
  @visibleForTesting
  void debugAttach(void Function(String json) send) => _attach(send);

  /// Stands in for the Player in tests.
  @visibleForTesting
  void debugReceive(CadmorePlayerEvent event) => _receive(event);

  void dispose() {
    _send = null;
    _events.close();
  }
}
