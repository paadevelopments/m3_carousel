import 'dart:ui' as ui show Image;
import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:motor/motor.dart';

/// Spring parameters for the container transform.
@immutable
class M3CarouselSpring {
  /// Creates spring parameters.
  const M3CarouselSpring({required this.stiffness, required this.damping});

  /// Default expressive spatial spring with slight overshoot.
  static const M3CarouselSpring expressiveSpatialDefault = M3CarouselSpring(
    stiffness: 380,
    damping: 0.8,
  );

  /// Spring stiffness.
  final double stiffness;

  /// Damping ratio.
  final double damping;
}

/// Default scrim opacity behind an open container transform.
const double _defaultTransformScrimOpacity = 0.32;

SpringMotion _cardSpringMotion(M3CarouselSpring spring) =>
    const MaterialSpringMotion.expressiveSpatialDefault().copyWith(
      stiffness: spring.stiffness,
      damping: spring.damping,
    );

/// Pixels of the origin content painted inside the morphing container.
class _CarouselTransformSnapshot {
  const _CarouselTransformSnapshot(this.image, this.rect);

  final ui.Image image;

  /// Snapshot bounds relative to the origin rect's top-left.
  final Rect rect;
}

/// Captures [object] for the cross-fade, or null when it has not painted yet.
_CarouselTransformSnapshot? _captureOriginSnapshot(
  BuildContext context,
  RenderRepaintBoundary? object,
  Rect origin,
) {
  if (object == null ||
      !object.attached ||
      !object.hasSize ||
      object.size.isEmpty) {
    return null;
  }
  // Last painted layer: no wait for a pending repaint (e.g. a tap pulse).
  // [RenderRepaintBoundary.toImageSync] asserts when a repaint is pending.
  // ignore: invalid_use_of_protected_member
  final ContainerLayer? layer = object.layer;
  if (layer is! OffsetLayer) {
    return null;
  }
  final ui.Image image = layer.toImageSync(
    Offset.zero & object.size,
    pixelRatio: MediaQuery.devicePixelRatioOf(context),
  );
  final Offset topLeft = object.localToGlobal(Offset.zero) - origin.topLeft;
  return _CarouselTransformSnapshot(image, topLeft & object.size);
}

/// Handle for an in-flight card container transform.
class M3CarouselContainerTransformHandle<T extends Object?> {
  M3CarouselContainerTransformHandle._(this.future, this._close);

  /// Completes when the transform finishes closing.
  final Future<T?> future;

  final void Function([T? result]) _close;

  /// Reverses the morph and dismisses the route.
  void close([T? result]) => _close(result);
}

/// Opens a container transform from a card's rect to a full-screen surface.
class M3CarouselContainerTransform {
  M3CarouselContainerTransform._();

  /// Morphs from [origin] into a full-screen destination built by [builder].
  ///
  /// When [originBoundary] is the render object of a [RepaintBoundary] around
  /// the origin's content, that content cross-fades out as the container grows
  /// and back in as it returns.
  static M3CarouselContainerTransformHandle<T> show<T extends Object?>({
    required BuildContext context,
    required Rect origin,
    required double originRadius,
    required Color originColor,
    required WidgetBuilder builder,
    Color? scrimColor,
    Color? openColor,
    double endRadius = 0,
    double contentFadeStart = 0.4,
    double contentVisibleAt = 0.55,
    M3CarouselSpring motion = M3CarouselSpring.expressiveSpatialDefault,
    RenderRepaintBoundary? originBoundary,
  }) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color schemeScrim =
        scrimColor ??
        scheme.scrim.withValues(alpha: _defaultTransformScrimOpacity);
    final Color destinationColor = openColor ?? scheme.surface;

    late final _CarouselContainerTransformPageRoute<T> route;
    void Function([T? result])? requestClose;

    route = _CarouselContainerTransformPageRoute<T>(
      snapshot: _captureOriginSnapshot(context, originBoundary, origin),
      origin: origin,
      originRadius: originRadius,
      originColor: originColor,
      openColor: destinationColor,
      scrimColor: schemeScrim,
      endRadius: endRadius,
      contentFadeStart: contentFadeStart,
      contentVisibleAt: contentVisibleAt,
      motion: motion,
      builder: builder,
      onCloseReady: (void Function([T? result]) close) {
        requestClose = close;
      },
    );

    final Future<T?> future = Navigator.of(context).push<T>(route);
    return M3CarouselContainerTransformHandle<T>._(future, ([T? result]) {
      requestClose?.call(result);
    });
  }
}

/// Provides [close] to a card container-transform destination.
class M3CarouselContainerTransformScope extends InheritedWidget {
  /// Creates a transform scope.
  const M3CarouselContainerTransformScope({
    required this.close,
    required super.child,
    super.key,
  });

  /// Closes the active container transform.
  final void Function([Object? result]) close;

  /// Closes the nearest open container transform.
  static void closeOf(BuildContext context, [Object? result]) {
    final M3CarouselContainerTransformScope? scope = context
        .dependOnInheritedWidgetOfExactType<
          M3CarouselContainerTransformScope
        >();
    assert(scope != null, 'No M3CarouselContainerTransformScope found.');
    scope!.close(result);
  }

  /// Returns the nearest scope, or null.
  static M3CarouselContainerTransformScope? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<
          M3CarouselContainerTransformScope
        >();
  }

  @override
  bool updateShouldNotify(M3CarouselContainerTransformScope oldWidget) =>
      close != oldWidget.close;
}

class _CarouselContainerTransformPageRoute<T> extends PageRoute<T> {
  _CarouselContainerTransformPageRoute({
    required this.snapshot,
    required this.origin,
    required this.originRadius,
    required this.originColor,
    required this.openColor,
    required this.scrimColor,
    required this.endRadius,
    required this.contentFadeStart,
    required this.contentVisibleAt,
    required this.motion,
    required this.builder,
    required this.onCloseReady,
  });

  final _CarouselTransformSnapshot? snapshot;
  final Rect origin;
  final double originRadius;
  final Color originColor;
  final Color openColor;
  final Color scrimColor;
  final double endRadius;
  final double contentFadeStart;
  final double contentVisibleAt;
  final M3CarouselSpring motion;
  final WidgetBuilder builder;
  final void Function(void Function([T? result]) close) onCloseReady;

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => false;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _CarouselContainerTransformHost<T>(
      snapshot: snapshot,
      origin: origin,
      originRadius: originRadius,
      originColor: originColor,
      openColor: openColor,
      scrimColor: scrimColor,
      endRadius: endRadius,
      contentFadeStart: contentFadeStart,
      contentVisibleAt: contentVisibleAt,
      motion: motion,
      builder: builder,
      onCloseReady: onCloseReady,
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

class _CarouselContainerTransformHost<T> extends StatefulWidget {
  const _CarouselContainerTransformHost({
    required this.snapshot,
    required this.origin,
    required this.originRadius,
    required this.originColor,
    required this.openColor,
    required this.scrimColor,
    required this.endRadius,
    required this.contentFadeStart,
    required this.contentVisibleAt,
    required this.motion,
    required this.builder,
    required this.onCloseReady,
  });

  final _CarouselTransformSnapshot? snapshot;
  final Rect origin;
  final double originRadius;
  final Color originColor;
  final Color openColor;
  final Color scrimColor;
  final double endRadius;
  final double contentFadeStart;
  final double contentVisibleAt;
  final M3CarouselSpring motion;
  final WidgetBuilder builder;
  final void Function(void Function([T? result]) close) onCloseReady;

  @override
  State<_CarouselContainerTransformHost<T>> createState() =>
      _CarouselContainerTransformHostState<T>();
}

class _CarouselContainerTransformHostState<T>
    extends State<_CarouselContainerTransformHost<T>>
    with TickerProviderStateMixin {
  late final SingleMotionController _progress;
  bool _closing = false;
  bool _contentVisible = false;
  bool _allowPop = false;
  T? _pendingResult;

  /// Built once so spring ticks do not rebuild the destination every frame.
  late final Widget _destination = Builder(builder: widget.builder);

  @override
  void initState() {
    super.initState();
    _progress =
        SingleMotionController(
          motion: _cardSpringMotion(widget.motion),
          vsync: this,
        )..addListener(() {
          if (!mounted) {
            return;
          }
          setState(() {});
          if (!_closing &&
              !_contentVisible &&
              _progress.value >= widget.contentVisibleAt) {
            setState(() => _contentVisible = true);
          }
        });
    widget.onCloseReady(_requestClose);
    _progress.animateTo(1);
  }

  @override
  void dispose() {
    _progress.dispose();
    widget.snapshot?.image.dispose();
    super.dispose();
  }

  Future<void> _requestClose([T? result]) async {
    if (_allowPop || _closing) {
      return;
    }
    _closing = true;
    _pendingResult = result;
    if (mounted) {
      setState(() => _contentVisible = false);
    }
    await _progress.animateTo(0);
    if (!mounted) {
      return;
    }
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final NavigatorState navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop(_pendingResult);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.sizeOf(context);
    final Rect openRect = Offset.zero & screen;
    final double t = _progress.value.clamp(0.0, 1.0);
    final Rect rect = Rect.lerp(widget.origin, openRect, t)!;
    final double radius = lerpDouble(
      widget.originRadius,
      widget.endRadius,
      Curves.easeOut.transform(t),
    )!;
    final Color fill =
        Color.lerp(widget.originColor, widget.openColor, t) ?? widget.openColor;
    final double scrimOpacity = Curves.easeOut.transform(t);
    final double fadeSpan = (1 - widget.contentFadeStart).clamp(0.01, 1.0);
    final double contentOpacity = Curves.easeOut.transform(
      ((t - widget.contentFadeStart) / fadeSpan).clamp(0.0, 1.0),
    );

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          return;
        }
        _requestClose(result is T ? result : null);
      },
      child: M3CarouselContainerTransformScope(
        close: ([Object? result]) => _requestClose(result is T ? result : null),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _requestClose(),
              child: ColoredBox(
                color: widget.scrimColor.withValues(
                  alpha: widget.scrimColor.a * scrimOpacity,
                ),
              ),
            ),
            Positioned(
              left: rect.left,
              top: rect.top,
              width: rect.width,
              height: rect.height,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: ColoredBox(
                  color: fill,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      if (!_contentVisible)
                        const SizedBox.expand()
                      else
                        Opacity(opacity: contentOpacity, child: _destination),
                      ?_originContent(t),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Origin content cross-fading out as the container grows (in on close).
  Widget? _originContent(double t) {
    final _CarouselTransformSnapshot? snapshot = widget.snapshot;
    final double fadeEnd = widget.contentFadeStart.clamp(0.01, 1.0);
    if (snapshot == null || t >= fadeEnd) {
      return null;
    }
    final double opacity =
        1 - Curves.easeOut.transform((t / fadeEnd).clamp(0.0, 1.0));
    return Positioned(
      left: snapshot.rect.left,
      top: snapshot.rect.top,
      width: snapshot.rect.width,
      height: snapshot.rect.height,
      child: IgnorePointer(
        child: RawImage(
          image: snapshot.image,
          width: snapshot.rect.width,
          height: snapshot.rect.height,
          fit: BoxFit.fill,
          opacity: AlwaysStoppedAnimation<double>(opacity),
        ),
      ),
    );
  }
}
