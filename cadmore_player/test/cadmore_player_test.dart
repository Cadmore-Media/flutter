import 'dart:convert';

import 'package:cadmore_player/cadmore_player.dart';
import 'package:flutter_test/flutter_test.dart';

CadmorePlayerEvent said(Map<String, Object?> message) =>
    CadmorePlayerEvent.parse(jsonEncode(message))!;

void main() {
  test('reads an event, and ignores layout messages', () {
    final event = said({
      'method': 'percent_watched',
      'id': 'a',
      'percent': '7.85',
    });
    expect(event.id, 'a');
    expect(event.data['percent'], '7.85');
    expect(
      CadmorePlayerEvent.parse('{"method":"height_v2","height":3}'),
      isNull,
    );
    expect(CadmorePlayerEvent.parse('not json'), isNull);
  });

  test('holds commands until the Player has loaded', () {
    final sent = <String>[];
    final player = CadmorePlayerController()..debugAttach(sent.add);
    player.play();
    player.startAt(30);
    expect(sent, isEmpty);

    player.debugReceive(said({'method': 'playerLoaded'}));
    expect(sent, [
      '{"method":"play"}',
      '{"method":"startAt","startSeconds":30}',
    ]);
  });

  test('a question gets the reply event as its answer', () async {
    final player = CadmorePlayerController()..debugAttach((_) {});
    player.debugReceive(said({'method': 'playerLoaded'}));

    final time = player.currentTime();
    await Future<void>.delayed(Duration.zero);
    player.debugReceive(
      said({'method': 'currentTime', 'time': '00:01:05:250'}),
    );
    expect(
      await time,
      const Duration(minutes: 1, seconds: 5, milliseconds: 250),
    );
  });
}
