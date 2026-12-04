import 'package:flutter/material.dart';

class StaggeredEntranceList extends StatefulWidget {
  final List<Widget> children;
  final List<double> spacingAfter;

  const StaggeredEntranceList({
    super.key,
    required this.children,
    this.spacingAfter = const [],
  });

  @override
  State<StaggeredEntranceList> createState() => _StaggeredEntranceListState();
}

class _StaggeredEntranceListState extends State<StaggeredEntranceList>
    with SingleTickerProviderStateMixin {
  static const _itemDuration = Duration(milliseconds: 380);
  static const _staggerDelay = Duration(milliseconds: 70);

  late final AnimationController _controller;
  late List<Animation<double>> _opacityAnimations;
  late List<Animation<Offset>> _slideAnimations;
  int? _lastActivationToken;
  bool _hasInitialized = false;

  Duration get _totalDuration {
    if (widget.children.length < 2) return _itemDuration;
    return _itemDuration +
        Duration(
          milliseconds:
              _staggerDelay.inMilliseconds * (widget.children.length - 1),
        );
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _totalDuration);
    _createAnimations();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final activationToken = StaggeredTabActivationScope.maybeOf(context);
    final isFirstBuild = !_hasInitialized;
    final wasReactivated =
        _hasInitialized && activationToken != _lastActivationToken;
    _lastActivationToken = activationToken;
    _hasInitialized = true;

    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _controller.value = 1;
    } else if (isFirstBuild || wasReactivated) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant StaggeredEntranceList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.children.length != widget.children.length) {
      _controller.duration = _totalDuration;
      _createAnimations();
      if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  void _createAnimations() {
    final totalMilliseconds = _totalDuration.inMilliseconds;
    _opacityAnimations = List<Animation<double>>.generate(
      widget.children.length,
      (index) {
        final interval = _intervalFor(index, totalMilliseconds);
        return _controller.drive(CurveTween(curve: interval));
      },
    );
    _slideAnimations = List<Animation<Offset>>.generate(
      widget.children.length,
      (index) {
        final interval = _intervalFor(index, totalMilliseconds);
        return Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).chain(CurveTween(curve: interval)).animate(_controller);
      },
    );
  }

  Interval _intervalFor(int index, int totalMilliseconds) {
    final start = _staggerDelay.inMilliseconds * index;
    final end = start + _itemDuration.inMilliseconds;
    return Interval(
      (start / totalMilliseconds).clamp(0.0, 1.0),
      (end / totalMilliseconds).clamp(0.0, 1.0),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < widget.children.length; index++) ...[
            FadeTransition(
              opacity: _opacityAnimations[index],
              child: SlideTransition(
                position: _slideAnimations[index],
                child: widget.children[index],
              ),
            ),
            if (index < widget.spacingAfter.length &&
                widget.spacingAfter[index] > 0)
              SizedBox(height: widget.spacingAfter[index]),
          ],
        ],
      ),
      builder: (context, child) => child!,
    );
  }
}

class StaggeredTabActivationScope extends InheritedWidget {
  final int activationToken;

  const StaggeredTabActivationScope({
    super.key,
    required this.activationToken,
    required super.child,
  });

  static int? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<StaggeredTabActivationScope>()
        ?.activationToken;
  }

  @override
  bool updateShouldNotify(StaggeredTabActivationScope oldWidget) {
    return activationToken != oldWidget.activationToken;
  }
}
