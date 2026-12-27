import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:percent_indicator/multi_segment_linear_indicator.dart';

void main() {
  final blue =
      SegmentLinearIndicator(percent: 0.3, color: const Color(0xff0000ff));
  final green =
      SegmentLinearIndicator(percent: 0.4, color: const Color(0xff00ff00));
  final bar = find.byType(CustomPaint);

  Widget indicator(
    List<SegmentLinearIndicator> segments, {
    bool animation = false,
    bool animateFromLastPercent = false,
    VoidCallback? onAnimationEnd,
  }) {
    return Center(
      child: MultiSegmentLinearIndicator(
        width: 100,
        lineHeight: 10,
        padding: EdgeInsets.zero,
        segments: segments,
        animation: animation,
        animateFromLastPercent: animateFromLastPercent,
        animationDuration: 200,
        onAnimationEnd: onAnimationEnd,
      ),
    );
  }

  testWidgets('adds segments to an initially empty list in place',
      (tester) async {
    final segments = <SegmentLinearIndicator>[];
    await tester.pumpWidget(indicator(segments));

    segments.add(blue);
    await tester.pumpWidget(indicator(segments));
    expect(tester.takeException(), isNull);
    expect(
        bar, paints..path(color: blue.color, includes: [const Offset(29, 5)]));

    segments.clear();
    await tester.pumpWidget(indicator(segments));
    expect(bar, paintsNothing);
  });

  testWidgets('animates a new segment from zero and keeps the previous width',
      (tester) async {
    await tester.pumpWidget(
        indicator([blue], animation: true, animateFromLastPercent: true));
    await tester.pumpAndSettle();

    await tester.pumpWidget(indicator([blue, green],
        animation: true, animateFromLastPercent: true));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      bar,
      paints
        ..path(color: blue.color, includes: [const Offset(29, 5)])
        ..path(
            color: green.color,
            includes: [const Offset(49, 5)],
            excludes: [const Offset(51, 5)]),
    );
    await tester.pumpAndSettle();
    expect(
        bar,
        paints
          ..path(color: blue.color)
          ..path(color: green.color, includes: [const Offset(69, 5)]));
  });

  testWidgets('adds a segment in place and removes it mid-animation',
      (tester) async {
    final segments = [blue];
    await tester.pumpWidget(indicator(segments, animation: true));
    await tester.pumpAndSettle();

    segments.add(green);
    await tester.pumpWidget(indicator(segments, animation: true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(
        bar,
        paints
          ..path(color: blue.color)
          ..path(color: green.color));

    await tester.pumpWidget(indicator([blue], animation: true));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
        bar, paints..path(color: blue.color, includes: [const Offset(29, 5)]));
  });

  testWidgets('uses the previous segments until the parent rebuilds',
      (tester) async {
    final segments = [blue];
    await tester.pumpWidget(indicator(segments, animation: true));

    segments.add(green);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(
        bar, paints..path(color: blue.color, includes: [const Offset(14, 5)]));

    await tester.pumpWidget(indicator(segments, animation: true));
    await tester.pumpAndSettle();
    expect(
        bar,
        paints
          ..path(color: blue.color)
          ..path(color: green.color, includes: [const Offset(69, 5)]));
  });

  testWidgets('enabling animation with unchanged percentages keeps the width',
      (tester) async {
    await tester.pumpWidget(indicator([blue]));
    final recolored = SegmentLinearIndicator(
      percent: blue.percent,
      color: green.color,
    );
    await tester.pumpWidget(indicator(
      [recolored],
      animation: true,
      onAnimationEnd: () => fail('No animation should have started'),
    ));

    expect(
        bar, paints..path(color: green.color, includes: [const Offset(29, 5)]));
    await tester.pumpAndSettle();
  });

  testWidgets('fires one completion per animation as the segment count changes',
      (tester) async {
    var completions = 0;
    Future<void> update(List<SegmentLinearIndicator> segments) async {
      await tester.pumpWidget(indicator(
        segments,
        animation: true,
        onAnimationEnd: () => completions++,
      ));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(indicator([blue]));
    await update([blue, green]);
    expect(completions, 1);
    await update([blue]);
    expect(completions, 2);
    await update([blue]);
    expect(completions, 2);
  });
}
