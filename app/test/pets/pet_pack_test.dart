// The shipped vector moon fox, optional pack features and malformed data.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:dsh_app/pets/pet_pack.dart';
import 'package:dsh_app/pets/pet_state.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

Map<String, Object?> _json(String id) =>
    jsonDecode(File('assets/pets/$id/pack.json').readAsStringSync()) as Map<String, Object?>;

/// A [math.Random] whose draw is fixed, so a pick can be checked.
class _Pick implements math.Random {
  _Pick(this.index);

  final int index;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) => index % max;
}

void main() {
  group('云昭', () {
    test('canvas, smooth sheets, foot point, body', () {
      expect(fox.id, 'yunzhao');
      expect(fox.name, '云昭');
      expect(fox.scale, 1);
      expect(fox.pixelArt, isFalse);
      expect(fox.canvas, const Size(192, 192));
      expect(fox.anchorX, 83);
      expect(fox.baseline, 175);
      expect(fox.contentBox, const Rect.fromLTWH(14, 23, 138, 152));
    });

    test('cells sit in a grid of cols, cropped to box', () {
      final idle = fox.animFor(PetStateName.idle);
      expect(idle.name, 'idle');
      expect(idle.frameWidth, idle.box.width * fox.scale);
      expect(idle.frameHeight, idle.box.height * fox.scale);
      expect(idle.sourceRect(0), Rect.fromLTWH(0, 0, idle.frameWidth.toDouble(), idle.frameHeight.toDouble()));
      final next = idle.sourceRect(idle.cols);
      expect(next.left, 0, reason: 'cell `cols` starts the second row');
      expect(next.top, idle.frameHeight.toDouble());
      expect(idle.durationMs, idle.frames.fold<int>(0, (s, f) => s + f.ms));
    });

    test('every sheet fits a 4096 texture', () {
      for (final a in fox.animations.values) {
        final cells = a.frames.map((f) => f.i).reduce((x, y) => x > y ? x : y) + 1;
        final rows = (cells / a.cols).ceil();
        expect(a.cols * a.frameWidth, lessThanOrEqualTo(4096), reason: a.name);
        expect(rows * a.frameHeight, lessThanOrEqualTo(4096), reason: a.name);
      }
    });

    test('states and tiers pick their animations', () {
      expect(fox.animFor(PetStateName.thinking).name, 'thinking');
      expect(fox.animFor(PetStateName.working, tier: 1).name, 'typing');
      expect(fox.animFor(PetStateName.working, tier: 2).name, 'building');
      expect(fox.animFor(PetStateName.working, tier: 3).name, 'building');
      expect(fox.animFor(PetStateName.working, tier: 7).name, 'building');
      expect(fox.animFor(PetStateName.juggling, tier: 1).name, 'juggling');
      expect(fox.animFor(PetStateName.juggling, tier: 2).name, 'conducting');
      expect(fox.animFor(PetStateName.notification).name, 'notification');
      expect(fox.animFor(PetStateName.attention).name, 'happy');
      expect(fox.animFor(PetStateName.error).name, 'error');
      expect(fox.animFor(PetStateName.sweeping).name, 'sweeping');
      expect(fox.animFor(PetStateName.carrying).name, 'carrying');
      expect(fox.animFor(PetStateName.sleeping).name, 'sleeping');
      expect(fox.animFor(PetStateName.waking).name, 'waking');
    });

    test('reactions, walking, waking, timings', () {
      expect(fox.reaction('tapLeft')!.name, 'poke-left');
      expect(fox.reaction('tapRight')!.name, 'poke-right');
      expect(fox.reaction('tickle')!.name, 'tickle');
      expect(fox.reaction('drag')!.name, 'drag');
      expect(fox.reaction('tapLeft')!.loop, isFalse);
      expect(fox.reaction('drag')!.loop, isTrue);
      expect(fox.roam.name, 'roam');
      expect(fox.roamFacing, PetFacing.left);
      expect(fox.mirrorWalking(right: true), isTrue, reason: 'drawn facing left');
      expect(fox.mirrorWalking(right: false), isFalse);
      expect(fox.wakeDuration, 1392);
      expect(fox.autoReturn.containsKey('notification'), isFalse, reason: 'notification waits until handled');
      expect(fox.sleepAfter, const Duration(seconds: 60));
      expect(fox.bonus, isEmpty);
    });

    test('hit boxes: byAnim, then sleeping, then wide, then default', () {
      final hits = <String, Object?>{
        'default': {'x': 14, 'y': 23, 'w': 138, 'h': 152},
        'sleeping': {'x': 14, 'y': 40, 'w': 140, 'h': 135},
        'wide': {'x': 12, 'y': 23, 'w': 172, 'h': 152},
        'wideAnims': ['sleeping', 'roam', 'drag'],
        'sleepingAnims': ['sleeping', 'drag'],
        'byAnim': {
          'drag': {'x': 12, 'y': 15, 'w': 138, 'h': 150},
        },
      };
      final fox = PetPack.parse({..._json('yunzhao'), 'hitBoxes': hits});
      Rect rect(Object? m) {
        final r = m! as Map<String, Object?>;
        return Rect.fromLTWH(
          (r['x']! as num).toDouble(),
          (r['y']! as num).toDouble(),
          (r['w']! as num).toDouble(),
          (r['h']! as num).toDouble(),
        );
      }

      final byAnim = hits['byAnim']! as Map<String, Object?>;
      for (final MapEntry(:key, :value) in byAnim.entries) {
        expect(fox.hitBoxFor(fox.animations[key]!), rect(value), reason: key);
      }
      for (final name in (hits['sleepingAnims']! as List).cast<String>()) {
        if (byAnim.containsKey(name)) continue;
        expect(fox.hitBoxFor(fox.animations[name]!), rect(hits['sleeping']), reason: name);
      }
      for (final name in (hits['wideAnims']! as List).cast<String>()) {
        if (byAnim.containsKey(name) || (hits['sleepingAnims']! as List).contains(name)) continue;
        expect(fox.hitBoxFor(fox.animations[name]!), rect(hits['wide']), reason: name);
      }
      expect(fox.hitBoxFor(fox.animations['idle']!), rect(hits['default']));
      expect(fox.hitBoxFor(fox.animations['thinking']!), rect(hits['default']), reason: 'the cloud is no body');
    });

    test('idle extras with their play times and interval', () {
      expect(fox.idles.map((e) => e.anim), ['look']);
      expect(fox.idles.map((e) => e.ms), [2240]);
      expect(fox.idleEvery.min, 14000);
      expect(fox.idleEvery.max, 42000);
      expect(fox.idleEvery.draw(0), const Duration(seconds: 14));
      expect(fox.idleEvery.draw(0.999999), const Duration(seconds: 42));
      // The median of min + Exp(mean − min) ≈ 14 + 9 × ln 2 s.
      expect(fox.idleEvery.draw(0.5).inSeconds, inInclusiveRange(19, 21));
    });
  });

  test('optional front-facing walk and completion extras', () {
    final alternate = PetPack.parse({
      ..._json('yunzhao'),
      'roam': {'anim': 'roam', 'faces': 'front'},
      'bonus': {
        'attention': {
          'anims': ['happy', 'tickle'],
          'chance': 0.2,
        },
      },
    });
    expect(alternate.roamFacing, PetFacing.front);
    expect(alternate.mirrorWalking(right: true), isFalse);
    expect(alternate.mirrorWalking(right: false), isFalse);
    final bonus = alternate.bonusOf(PetStateName.attention)!;
    expect(bonus.anims, unorderedEquals(['happy', 'tickle']));
    expect(bonus.chance, 0.2);
  });

  group('reactions may list several animations (arrays and numbered keys)', () {
    PetPack withReactions(Object? reactions) => PetPack.parse({..._json('yunzhao'), 'reactions': reactions});

    test('a string is one animation, an array is a list', () {
      final pack = withReactions({
        'tapLeft': 'poke-left',
        'tickle': ['tickle', 'poke-left'],
      });
      expect(pack.reactions['tapLeft'], ['poke-left']);
      expect(pack.reactions['tickle'], ['tickle', 'poke-left']);
    });

    test('an empty array is no reaction, not an error', () {
      final pack = withReactions({'tapLeft': [], 'tickle': 'tickle'});
      expect(pack.reactions.containsKey('tapLeft'), isFalse);
      expect(pack.reaction('tapLeft'), isNull);
      expect(pack.reactions['tickle'], ['tickle']);
    });

    test('every name in an array must be an animation', () {
      expect(
        () => withReactions({
          'tickle': ['tickle', 'nope'],
        }),
        throwsFormatException,
      );
      expect(() => withReactions({'tickle': 42}), throwsFormatException, reason: 'neither a name nor an array');
      expect(() => withReactions({'tickle': 'tickle', 'tickle2': 'nope'}), throwsFormatException);
    });

    test('numbered keys merge into the plain one, whatever their order', () {
      final pack = withReactions({'tickle2': 'poke-left', 'tickle': 'tickle', 'tickle3': 'drag'});
      // The base name stays first: it is the one older apps play.
      expect(pack.reactions['tickle'], ['tickle', 'poke-left', 'drag']);
      expect(pack.reactions.keys, ['tickle']);
      expect(pack.reaction('tickle')!.name, 'tickle');
      expect(pack.reactionOutOf('tickle', _Pick(2))!.name, 'drag');
    });

    test('a numbered key without its plain one is a reaction of its own', () {
      final pack = withReactions({
        'tickle2': 'poke-left',
        'tickle3': ['drag', 'tickle'],
      });
      expect(pack.reactions['tickle2'], ['poke-left']);
      expect(pack.reactions['tickle3'], ['drag', 'tickle']);
      expect(pack.reactions.containsKey('tickle'), isFalse);
      // An empty base name is the same as no base name.
      final noBase = withReactions({'tickle': [], 'tickle2': 'poke-left'});
      expect(noBase.reactions, {
        'tickle2': ['poke-left'],
      });
    });

    test('arrays and numbered keys mix', () {
      final pack = withReactions({
        'tickle': ['tickle', 'poke-left'],
        'tickle2': 'drag',
      });
      expect(pack.reactions['tickle'], ['tickle', 'poke-left', 'drag']);
    });

    test('reaction() is the first; reactionOutOf() picks one per play', () {
      final pack = withReactions({
        'tapLeft': 'poke-left',
        'tickle': ['tickle', 'poke-left', 'drag'],
      });
      expect(pack.reaction('tickle')!.name, 'tickle');
      expect(pack.reaction('tapLeft')!.name, 'poke-left');
      // A lone animation: that one, whatever the dice say.
      expect(pack.reactionOutOf('tapLeft', _Pick(1))!.name, 'poke-left');
      // Several: the dice pick one of them; every entry is reachable.
      expect(pack.reactionOutOf('tickle', _Pick(0))!.name, 'tickle');
      expect(pack.reactionOutOf('tickle', _Pick(1))!.name, 'poke-left');
      expect(pack.reactionOutOf('tickle', _Pick(2))!.name, 'drag');
      expect(pack.reactionOutOf('nope', _Pick(0)), isNull);
    });
  });

  group('a pack that only writes idle still works', () {
    Map<String, Object?> animation(String sheet) => {
      'sheet': sheet,
      'frameW': 16,
      'frameH': 16,
      'cols': 1,
      'box': {'x': 0, 'y': 0, 'w': 16, 'h': 16},
      'frames': [
        {'i': 0, 'ms': 100},
      ],
    };

    Map<String, Object?> minimal({Map<String, Object?>? animations, Map<String, Object?>? states}) => {
      'schema': 1,
      'id': 'min',
      'canvas': {'w': 16, 'h': 16},
      'contentBox': {'x': 0, 'y': 0, 'w': 16, 'h': 16},
      'animations': animations ?? {'idle': animation('idle.png')},
      'states':
          states ??
          {
            'idle': ['idle'],
          },
    };

    test('states and tiers it does not name play idle', () {
      final pack = PetPack.parse(minimal());
      for (final state in PetStateName.values) {
        expect(pack.animFor(state).name, 'idle', reason: state.name);
      }
      expect(pack.tiers, isEmpty);
      expect(pack.animFor(PetStateName.working, tier: 3).name, 'idle', reason: 'no tiers: the one animation');
      expect(pack.roam.name, 'idle');
      expect(pack.bonusOf(PetStateName.attention), isNull);
      // Missing boxes and timings fall back to the documented defaults.
      expect(pack.hitBoxFor(pack.animations['idle']!), pack.contentBox);
      expect(pack.playOf(pack.animations['idle']!), 100);
      expect(pack.wakeDuration, 1500);
    });

    test('a reaction it does not write is simply absent', () {
      final pack = PetPack.parse(minimal());
      expect(pack.reactions, isEmpty);
      for (final key in ['tapLeft', 'tapRight', 'tickle', 'annoyed', 'drag']) {
        expect(pack.reaction(key), isNull, reason: key);
        expect(pack.reactionOutOf(key, _Pick(0)), isNull, reason: key);
      }
    });

    test('idle extras fall back to the idle state’s second animation', () {
      final pack = PetPack.parse(
        minimal(
          animations: {'idle': animation('idle.png'), 'idle-look': animation('idle-look.png')},
          states: {
            'idle': ['idle', 'idle-look'],
          },
        ),
      );
      expect(pack.idlePool, isEmpty);
      expect(pack.idles.map((e) => e.anim), ['idle-look']);
      expect(pack.idles.single.ms, pack.animations['idle-look']!.durationMs * 2);
    });
  });

  group('broken packs are refused', () {
    Map<String, Object?> base() => _json('yunzhao');

    test('another schema', () {
      expect(() => PetPack.parse({...base(), 'schema': 2}), throwsFormatException);
    });

    test('a state naming a missing animation', () {
      final json = base();
      final states = {
        ...json['states']! as Map<String, Object?>,
        'error': ['nope'],
      };
      expect(() => PetPack.parse({...json, 'states': states}), throwsFormatException);
    });

    test('a frame without time', () {
      final json = base();
      final anims = {...json['animations']! as Map<String, Object?>};
      final idle = {...anims['idle']! as Map<String, Object?>};
      idle['frames'] = [
        {'i': 0, 'ms': 0},
      ];
      anims['idle'] = idle;
      expect(() => PetPack.parse({...json, 'animations': anims}), throwsFormatException);
    });

    test('a reaction naming a missing animation', () {
      final json = base();
      expect(
        () => PetPack.parse({
          ...json,
          'reactions': {'tapLeft': 'nope'},
        }),
        throwsFormatException,
      );
    });
  });
}
