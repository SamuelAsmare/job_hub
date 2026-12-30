import 'package:flutter/material.dart';

/// Centers short content while allowing it to scroll at large text sizes.
class ScrollableCenter extends StatelessWidget {
  const ScrollableCenter({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - padding.vertical)
                .clamp(0.0, double.infinity),
          ),
          child: child,
        ),
      ),
    );
  }
}
