part of 'carousel_wrapper.dart';

/// Tap handling and the container-transform launch for
/// [_CarouselWrapperState].
extension _CarouselWrapperTap on _CarouselWrapperState {
  Future<void> _handleTap(int index) async {
    if (widget.onTap != null) {
      M3CarouselHaptics.trigger(widget.haptic);
    }
    widget.onTap?.call(index);
    if (_pulseController.isAnimating) {
      return;
    }

    // Open the transform right away; the tap pulse plays underneath it.
    final M3CarouselItem item = _itemAt(index);
    final Widget? destination = item.transform;
    if (destination != null && item.enabled) {
      _openItemTransform(index, destination);
    }

    _rebuild(() {
      _activeIndex = index;
      _snapshotVisibleNeighbors(index, _viewportBox);
    });

    await _pulseController.forward();
    await _pulseController.reverse();

    if (mounted) {
      _rebuild(() {
        _activeIndex = null;
        _leftVisibleNeighborIndex = null;
        _rightVisibleNeighborIndex = null;
      });
    }
  }

  void _openItemTransform(int index, Widget destination) {
    RenderBox? box = _itemBoxes[index];
    if (box == null || !box.hasSize || !box.attached) {
      final RenderObject? object = _itemFocus[index].context
          ?.findRenderObject();
      if (object is RenderBox && object.hasSize && object.attached) {
        box = object;
      }
    }
    if (box == null) {
      return;
    }
    final Rect origin = box.localToGlobal(Offset.zero) & box.size;
    final theme = Theme.of(context);
    final radius = widget.shape is RoundedRectangleBorder
        ? (widget.shape! as RoundedRectangleBorder).borderRadius as BorderRadius
        : BorderRadius.zero;
    final M3CarouselContainerTransformHandle<void> handle =
        M3CarouselContainerTransform.show<void>(
          context: context,
          origin: origin,
          originRadius: radius.topLeft.x,
          originColor: theme.colorScheme.surface,
          builder: (BuildContext context) => destination,
          // Picture, scrim and labels only: no hover or press overlay.
          originBoundary: _itemContentBoundaries[index],
        );
    _rebuild(() {
      _transformHiddenIndex = index;
      _transformHiddenHandle = handle;
    });
    handle.future.whenComplete(() => _showTransformItem(handle));
  }

  /// Shows the item again once [handle]'s transform has closed.
  void _showTransformItem(M3CarouselContainerTransformHandle<void> handle) {
    if (!identical(_transformHiddenHandle, handle)) {
      return;
    }
    _transformHiddenHandle = null;
    if (mounted) {
      _rebuild(() => _transformHiddenIndex = null);
    } else {
      _transformHiddenIndex = null;
    }
  }
}
