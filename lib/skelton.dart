import 'dart:ui';
import 'package:flutter/material.dart';

/// Glassmorphism blue skeleton loader
class SkeletonItem extends StatefulWidget {
  final Axis direction;

  const SkeletonItem({Key? key, this.direction = Axis.vertical})
    : super(key: key);

  @override
  State<SkeletonItem> createState() => _SkeletonItemState();
}

class _SkeletonItemState extends State<SkeletonItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _animation = Tween<double>(begin: -1, end: 2).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Glass shimmer block
  Widget _glassBox({
    required double height,
    required double width,
    BorderRadius borderRadius = const BorderRadius.all(Radius.circular(14)),
  }) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return ClipRRect(
          borderRadius: borderRadius,
          child: Stack(
            children: [
              // Frosted background
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  height: height,
                  width: width,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: borderRadius,
                    border: Border.all(color: Colors.white.withOpacity(0.15)),
                  ),
                ),
              ),

              // Moving light shimmer
              Container(
                height: height,
                width: width,
                decoration: BoxDecoration(
                  borderRadius: borderRadius,
                  gradient: LinearGradient(
                    begin: Alignment(-1 + _animation.value, -0.3),
                    end: Alignment(1 + _animation.value, 0.3),
                    colors: [
                      Colors.transparent,
                      Colors.white.withOpacity(0.25),
                      Colors.transparent,
                    ],
                    stops: const [0.3, 0.5, 0.7],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Glass card container
  Widget _glassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.blue.withOpacity(0.25),
                Colors.blueAccent.withOpacity(0.15),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.direction == Axis.vertical) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: _glassCard(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _glassBox(
                  height: 70,
                  width: 70,
                  borderRadius: BorderRadius.circular(18),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _glassBox(height: 14, width: double.infinity),
                      const SizedBox(height: 14),
                      _glassBox(height: 14, width: 180),
                      const SizedBox(height: 14),
                      _glassBox(height: 14, width: 120),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Horizontal layout
    return Padding(
      padding: const EdgeInsets.all(14),
      child: _glassCard(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _glassBox(
                height: 90,
                width: double.infinity,
                borderRadius: BorderRadius.circular(18),
              ),
              const SizedBox(height: 18),
              _glassBox(height: 14, width: 150),
              const SizedBox(height: 14),
              _glassBox(height: 14, width: 100),
            ],
          ),
        ),
      ),
    );
  }
}
