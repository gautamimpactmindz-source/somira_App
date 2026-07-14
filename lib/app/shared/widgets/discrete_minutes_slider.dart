import 'package:flutter/material.dart';

/// Slider locked to [presetMinutes] stops (e.g. 20 / 30 / 60 min).
/// Thumb positions follow the actual minute values on a linear scale from
/// the smallest to largest preset—not equal spacing by index.
class DiscreteMinutesSlider extends StatefulWidget {
  const DiscreteMinutesSlider({
    super.key,
    required this.presetMinutes,
    required this.valueMinutes,
    required this.onChanged,
    required this.sliderAccent,
    this.enabled = true,
    this.inactiveTrackColor,
  });

  final List<int> presetMinutes;
  final double valueMinutes;
  final ValueChanged<double> onChanged;
  final Color sliderAccent;
  final bool enabled;
  final Color? inactiveTrackColor;

  @override
  State<DiscreteMinutesSlider> createState() => _DiscreteMinutesSliderState();
}

class _DiscreteMinutesSliderState extends State<DiscreteMinutesSlider>
    with SingleTickerProviderStateMixin {
  late int _selectedIndex;
  AnimationController? _snapController;
  Animation<double>? _snapAnimation;

  int get _stopCount => widget.presetMinutes.length;

  double get _minMinutes =>
      widget.presetMinutes.isEmpty ? 0 : widget.presetMinutes.first.toDouble();

  double get _maxMinutes =>
      widget.presetMinutes.isEmpty ? 0 : widget.presetMinutes.last.toDouble();

  @override
  void initState() {
    super.initState();
    _selectedIndex = _indexForMinutes(widget.valueMinutes);
  }

  @override
  void didUpdateWidget(covariant DiscreteMinutesSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_snapController == null) {
      final next = _indexForMinutes(widget.valueMinutes);
      if (next != _selectedIndex) {
        _selectedIndex = next;
      }
    }
  }

  @override
  void dispose() {
    _snapController?.dispose();
    super.dispose();
  }

  int _indexForMinutes(double minutes) {
    if (_stopCount == 0) return 0;
    var bestIndex = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < _stopCount; i++) {
      final distance = (minutes - widget.presetMinutes[i]).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        bestIndex = i;
      }
    }
    return bestIndex;
  }

  double _minutesForIndex(int index) {
    if (_stopCount == 0) return 0;
    return widget.presetMinutes[index.clamp(0, _stopCount - 1)].toDouble();
  }

  double get _displayMinutes =>
      _snapAnimation?.value ?? _minutesForIndex(_selectedIndex);

  void _commitIndex(int index) {
    if (index == _selectedIndex &&
        widget.valueMinutes == widget.presetMinutes[index].toDouble()) {
      return;
    }
    _selectedIndex = index;
    widget.onChanged(widget.presetMinutes[index].toDouble());
  }

  void _animateToIndex(int targetIndex) {
    final target = _minutesForIndex(targetIndex);
    final from = _displayMinutes;
    if ((from - target).abs() < 0.001) {
      setState(() => _selectedIndex = targetIndex);
      _commitIndex(targetIndex);
      return;
    }

    _snapController?.dispose();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _snapAnimation = Tween<double>(begin: from, end: target).animate(
      CurvedAnimation(parent: _snapController!, curve: Curves.easeOutCubic),
    )..addListener(() {
        if (mounted) setState(() {});
      });
    _snapController!.addStatusListener((status) {
      if (status != AnimationStatus.completed || !mounted) return;
      _snapAnimation = null;
      _snapController?.dispose();
      _snapController = null;
      setState(() => _selectedIndex = targetIndex);
      _commitIndex(targetIndex);
    });
    _snapController!.forward();
  }

  void _onDragUpdate(double rawMinutes) {
    _snapController?.stop();
    _snapController?.dispose();
    _snapController = null;
    _snapAnimation = null;

    final clamped = rawMinutes.clamp(_minMinutes, _maxMinutes);
    final index = _indexForMinutes(clamped);
    if (index != _selectedIndex) {
      setState(() => _selectedIndex = index);
      _commitIndex(index);
    } else {
      setState(() => _selectedIndex = index);
    }
  }

  void _onDragEnd(double rawMinutes) {
    final clamped = rawMinutes.clamp(_minMinutes, _maxMinutes);
    final targetIndex = _indexForMinutes(clamped);
    _animateToIndex(targetIndex);
  }

  @override
  Widget build(BuildContext context) {
    final inactive =
        widget.inactiveTrackColor ?? Colors.white.withValues(alpha: 0.9);
    final thumbValue = _displayMinutes.clamp(_minMinutes, _maxMinutes);

    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 3,
        activeTrackColor: widget.sliderAccent,
        inactiveTrackColor: inactive,
        thumbColor: widget.sliderAccent,
        overlayColor: widget.sliderAccent.withValues(alpha: 0.13),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
      ),
      child: Slider(
        min: _minMinutes,
        max: _maxMinutes,
        value: thumbValue,
        onChanged: widget.enabled ? _onDragUpdate : null,
        onChangeEnd: widget.enabled ? _onDragEnd : null,
      ),
    );
  }
}
