// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart'
    show CupertinoActivityIndicator, CupertinoButton, CupertinoColors, CupertinoTheme;
import 'package:flutter/material.dart'
    show ButtonStyle, CircularProgressIndicator, FilledButton, OutlinedButton, TextButton, Theme;
import 'package:flutter/widgets.dart';

import 'platform.dart';

/// How much a [BusyButton] stands out.
enum BusyButtonKind {
  /// Filled with the main colour, for the most important action.
  filled,

  /// Filled with a light shade of the main colour.
  tonal,

  /// With a line around it.
  outlined,

  /// Only text.
  plain,
}

/// A button that shows a spinner until its action is done, and ignores taps until then.
///
/// It keeps its size and its colours while it works. It is a Cupertino button on iOS and macOS, and a Material button
/// elsewhere. A [builder] puts the same behaviour in any other button.
class BusyButton extends StatefulWidget {
  /// Creates a button that waits for its action.
  const BusyButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.kind = BusyButtonKind.filled,
    this.busy = false,
    this.busyChild,
    this.spinner,
    this.spinnerSize = 18,
    this.atLeast = const Duration(milliseconds: 300),
    this.doneFor = Duration.zero,
    this.doneChild,
    this.shake = true,
    this.duration = const Duration(milliseconds: 200),
    this.color,
    this.foregroundColor,
    this.padding,
    this.borderRadius,
    this.busyLabel = 'In progress',
    this.doneLabel = 'Done',
    this.platform,
    this.builder,
  });

  /// What the button does. The button is busy until the future completes, and disabled when this is null.
  ///
  /// Return false when it did not work out, or let the error through. The button then shakes instead of showing that it
  /// is done. An error that is let through goes where it always goes, such as to your crash reports.
  final Future<Object?> Function()? onPressed;

  /// The label, usually a [Text].
  final Widget child;

  /// How much the button stands out.
  final BusyButtonKind kind;

  /// Makes the button busy from outside, for work that was started elsewhere.
  final bool busy;

  /// Shown beside the spinner, such as `Text('Sending…')`. It gets smaller to fit in the button when it has to.
  final Widget? busyChild;

  /// Shown instead of the spinner of the platform.
  final Widget? spinner;

  /// How wide and high the spinner and the tick are.
  final double spinnerSize;

  /// The least time the spinner is shown, so it does not flash when the action is quick.
  final Duration atLeast;

  /// How long a tick is shown after the action worked out. Zero for no tick.
  ///
  /// Only use it when [onPressed] returns false or throws when it fails. A tick would tell people it worked.
  final Duration doneFor;

  /// Shown instead of the tick.
  final Widget? doneChild;

  /// Whether the button shakes when the action fails. It never does when the person has asked for reduced motion.
  final bool shake;

  /// How long the change between label and spinner takes.
  final Duration duration;

  /// The colour of the button, or of its text and line when it is not filled.
  final Color? color;

  /// The colour of the label and the spinner.
  final Color? foregroundColor;

  /// The space around the label.
  final EdgeInsetsGeometry? padding;

  /// How round the corners are.
  final BorderRadius? borderRadius;

  /// What screen readers say after the label while the button is busy.
  final String busyLabel;

  /// What screen readers say after the label when the tick is shown.
  final String doneLabel;

  /// The platform whose look the button has. The one of the theme or device when null.
  final TargetPlatform? platform;

  /// Builds any other button. Give it both the `onPressed` and the `child` that are passed in.
  final Widget Function(BuildContext context, VoidCallback? onPressed, Widget child)? builder;

  @override
  State<BusyButton> createState() => _BusyButtonState();
}

enum _Phase { idle, busy, done }

class _BusyButtonState extends State<BusyButton> with SingleTickerProviderStateMixin {
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
  _Phase _phase = _Phase.idle;
  Timer? _timer;
  bool? _worked;

  _Phase get _shown => widget.busy ? _Phase.busy : _phase;

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void dispose() {
    _timer?.cancel();
    _shake.dispose();
    super.dispose();
  }

  Future<void> _press() async {
    // Two taps can arrive before the first one is on the screen.
    if (_shown != _Phase.idle) return;
    setState(() => _phase = _Phase.busy);
    _worked = null;
    _timer = Timer(widget.atLeast, _finish);
    var worked = false;
    try {
      worked = await widget.onPressed!() != false;
    } finally {
      _worked = worked;
      if (mounted && !_timer!.isActive) _finish();
    }
  }

  /// Runs when the action is done and the spinner was seen long enough, whichever comes last.
  void _finish() {
    final worked = _worked;
    if (worked == null) return;
    if (worked && widget.doneFor > Duration.zero) {
      setState(() => _phase = _Phase.done);
      _timer = Timer(widget.doneFor, () => setState(() => _phase = _Phase.idle));
      return;
    }
    setState(() => _phase = _Phase.idle);
    if (!worked && widget.shake && !_still) unawaited(_shake.forward(from: 0).orCancel.catchError((Object _) {}));
  }

  @override
  Widget build(BuildContext context) {
    final apple = isApple(context, widget.platform);
    final content = _Content(
      button: widget,
      phase: _shown,
      apple: apple,
      duration: _still ? Duration.zero : widget.duration,
    );
    // Still enabled while it is busy, so it keeps its colours and its focus. [_press] ignores what comes in.
    final onPressed = widget.onPressed == null && !widget.busy ? null : () => unawaited(_press());
    final button = widget.builder?.call(context, onPressed, content) ??
        (apple ? _cupertino(context, onPressed, content) : _material(context, onPressed, content));
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) {
        final t = _shake.value;
        return Transform.translate(offset: Offset(math.sin(t * math.pi * 6) * 6 * (1 - t), 0), child: child);
      },
      child: AbsorbPointer(absorbing: _shown != _Phase.idle, child: button),
    );
  }

  Widget _material(BuildContext context, VoidCallback? onPressed, Widget child) {
    final color = widget.color, ink = widget.foregroundColor, padding = widget.padding;
    final shape = widget.borderRadius == null ? null : RoundedRectangleBorder(borderRadius: widget.borderRadius!);
    final ButtonStyle style;
    switch (widget.kind) {
      case BusyButtonKind.filled:
        style = FilledButton.styleFrom(backgroundColor: color, foregroundColor: ink, padding: padding, shape: shape);
        return FilledButton(onPressed: onPressed, style: style, child: child);
      case BusyButtonKind.tonal:
        style = FilledButton.styleFrom(
          backgroundColor: color?.withAlpha(40),
          foregroundColor: ink ?? color,
          padding: padding,
          shape: shape,
        );
        return FilledButton.tonal(onPressed: onPressed, style: style, child: child);
      case BusyButtonKind.outlined:
        style = OutlinedButton.styleFrom(
          foregroundColor: ink ?? color,
          side: color == null ? null : BorderSide(color: color),
          padding: padding,
          shape: shape,
        );
        return OutlinedButton(onPressed: onPressed, style: style, child: child);
      case BusyButtonKind.plain:
        style = TextButton.styleFrom(foregroundColor: ink ?? color, padding: padding, shape: shape);
        return TextButton(onPressed: onPressed, style: style, child: child);
    }
  }

  Widget _cupertino(BuildContext context, VoidCallback? onPressed, Widget child) {
    final colors = hasTheme(context) ? Theme.of(context).colorScheme : null;
    final cupertino = CupertinoTheme.of(context);
    final main = widget.color ?? colors?.primary ?? cupertino.primaryColor;
    final filled = widget.kind == BusyButtonKind.filled;
    final ink = onPressed == null
        ? CupertinoColors.tertiaryLabel.resolveFrom(context)
        : widget.foregroundColor ??
            (filled ? (widget.color == null ? colors?.onPrimary : null) ?? cupertino.primaryContrastingColor : main);
    final radius = widget.borderRadius ?? BorderRadius.circular(12);
    final button = CupertinoButton(
      onPressed: onPressed,
      padding: widget.padding ??
          (widget.kind == BusyButtonKind.plain ? null : const EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
      borderRadius: radius,
      color: switch (widget.kind) {
        BusyButtonKind.filled => main,
        BusyButtonKind.tonal => main.withAlpha(40),
        _ => null,
      },
      child: DefaultTextStyle.merge(
        style: TextStyle(color: ink, fontWeight: FontWeight.w600),
        child: IconTheme.merge(data: IconThemeData(color: ink), child: child),
      ),
    );
    if (widget.kind != BusyButtonKind.outlined) return button;
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, border: Border.all(color: ink.withAlpha(100))),
      child: button,
    );
  }
}

/// The label, with the spinner or the tick over it. The label keeps its place, so the button keeps its size.
class _Content extends StatelessWidget {
  const _Content({required this.button, required this.phase, required this.apple, required this.duration});

  final BusyButton button;
  final _Phase phase;
  final bool apple;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final color = DefaultTextStyle.of(context).style.color ?? IconTheme.of(context).color;
    final size = button.spinnerSize;
    final over = switch (phase) {
      _Phase.idle => null,
      _Phase.busy => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: size,
              child: button.spinner ??
                  (apple
                      ? CupertinoActivityIndicator(radius: size / 2, color: color)
                      : CircularProgressIndicator(strokeWidth: size / 8, color: color)),
            ),
            if (button.busyChild case final child?) ...[const SizedBox(width: 8), child],
          ],
        ),
      _Phase.done =>
        button.doneChild ?? CustomPaint(size: Size.square(size), painter: _Tick(color ?? const Color(0xFF000000))),
    };
    return Semantics(
      value: switch (phase) {
        _Phase.idle => null,
        _Phase.busy => button.busyLabel,
        _Phase.done => button.doneLabel,
      },
      liveRegion: phase != _Phase.idle,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedOpacity(
            opacity: phase == _Phase.idle ? 1 : 0,
            duration: duration,
            alwaysIncludeSemantics: true,
            child: button.child,
          ),
          Positioned.fill(
            child: ExcludeSemantics(
              // Room for a spinner that is higher than the label, as the button has space around that.
              child: OverflowBox(
                maxHeight: double.infinity,
                child: AnimatedSwitcher(
                  duration: duration,
                  child: over == null
                      ? const SizedBox.shrink()
                      : KeyedSubtree(key: ValueKey(phase), child: FittedBox(fit: BoxFit.scaleDown, child: over)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Drawn, so that no icon font is needed.
class _Tick extends CustomPainter {
  _Tick(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.16, s * 0.54)
        ..lineTo(s * 0.4, s * 0.78)
        ..lineTo(s * 0.86, s * 0.26),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.13
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Tick old) => old.color != color;
}
