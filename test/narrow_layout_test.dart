// 狭い画面（スマートフォン）で画面が破綻しないことを見張る。
//
// 画面はもともとコンテンツ幅 620pt 想定で組んであり、iPhone 15 の 393pt では
// 「Jump to Anchor + Set here」の行と、アンカー微調整の行がはみ出していた。
// 速度の8段も1段 44px まで潰れてラベルが読めなかった。
// Flutter はレイアウトのはみ出しを例外として投げるので、それを検出に使う。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anchor_player/theme/app_theme.dart';
import 'package:anchor_player/ui/anchor_nudge_row.dart';
import 'package:anchor_player/ui/player_view.dart';

/// 代表的な狭い画面。iPhone 15 の論理解像度。
const Size _phone = Size(393, 852);

/// 比較用の広い画面（Windows の既定ウィンドウ相当）。
const Size _desktop = Size(900, 620);

class _NoopCommands implements PlayerCommands {
  @override
  void noSuchMethod(Invocation invocation) {}
}

Future<void> _pumpAt(WidgetTester tester, Size size, Widget child) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: child));
  await tester.pumpAndSettle();
}

const _playing = PlayerViewData(
  fileName: 'Ba_052.mp3',
  duration: Duration(seconds: 63),
  position: Duration(seconds: 12),
  anchor: Duration(seconds: 5),
  playing: true,
  speed: 0.8,
);

void main() {
  testWidgets('iPhone の幅でも再生画面がはみ出さない', (tester) async {
    await _pumpAt(
      tester,
      _phone,
      PlayerView(data: _playing, commands: _NoopCommands()),
    );

    // はみ出すと RenderFlex overflow が例外として上がる。
    expect(tester.takeException(), isNull);
  });

  testWidgets('iPhone の幅でも空状態がはみ出さない', (tester) async {
    await _pumpAt(
      tester,
      _phone,
      PlayerView(
        data: const PlayerViewData(
          recentPaths: ['/music/Ba_046.mp3', '/music/Ba_043.mp3'],
        ),
        commands: _NoopCommands(),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('狭くても操作はすべて残る', (tester) async {
    await _pumpAt(
      tester,
      _phone,
      PlayerView(data: _playing, commands: _NoopCommands()),
    );

    // 縦に積み替えるだけで、減るものがあってはいけない。
    expect(find.text('Jump to Anchor'), findsOneWidget);
    expect(find.text('Set here'), findsOneWidget);
    for (final label in ['−5', '−1', '−0.2', '+0.2', '+1', '+5']) {
      expect(find.text(label), findsOneWidget, reason: '微調整 $label が消えた');
    }
    for (final s in kSpeeds) {
      expect(find.text('${s}x'), findsOneWidget, reason: '速度 ${s}x が消えた');
    }
  });

  testWidgets('微調整の行は、狭いと時刻を上段へ逃がす', (tester) async {
    for (final size in [_phone, _desktop]) {
      await _pumpAt(
        tester,
        size,
        Scaffold(
          body: AnchorNudgeRow(
            anchor: const Duration(milliseconds: 12400),
            enabled: true,
            onNudge: (_) {},
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: '$size ではみ出した');
      expect(find.textContaining('00:12.4'), findsOneWidget);
    }
  });

  testWidgets('広い画面では1行のままにする', (tester) async {
    await _pumpAt(
      tester,
      _desktop,
      PlayerView(data: _playing, commands: _NoopCommands()),
    );

    expect(tester.takeException(), isNull);
    // 速度は8段を1本の連結セグメントで出す（狭いときだけ2行に割る）。
    expect(find.byType(SegmentedButton<double>), findsOneWidget);
  });
}
