import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum WatchShapeEnum { square, round }

/// Detects watch screen shape via native MethodChannel (WindowInsetsCompat.isRound).
/// Uses a builder pattern so only the appropriate widget tree is built.
///
/// Usage:
/// ```dart
/// WatchShape(
///   builder: (context, isRound, child) => isRound ? RoundUI() : SquareUI(),
/// )
/// ```
class WatchShape extends StatefulWidget {
  final Widget? child;
  final Widget Function(BuildContext context, bool isRound, Widget? child)
  builder;

  const WatchShape({super.key, required this.builder, this.child});

  @override
  State<WatchShape> createState() => _WatchShapeState();
}

class _WatchShapeState extends State<WatchShape> {
  static const platform = MethodChannel('com.example.lockate/shape');
  bool _isRound = false;
  bool _shapeDetected = false;

  @override
  void initState() {
    super.initState();
    _detectShape();
  }

  Future<void> _detectShape() async {
    try {
      final int result = await platform.invokeMethod('getShape');
      final bool isRound = result == 0; // 0=round, 1=square
      if (mounted) {
        setState(() {
          _isRound = isRound;
          _shapeDetected = true;
        });
      }
    } on PlatformException catch (e) {
      // Log error and default to round on error
      debugPrint('Error detecting shape: $e');
      if (mounted) {
        setState(() {
          _isRound = true;
          _shapeDetected = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_shapeDetected) {
      // Show loading state while shape is being detected
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return widget.builder(context, _isRound, widget.child);
  }
}
