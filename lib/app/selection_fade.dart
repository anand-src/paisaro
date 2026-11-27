import 'package:flutter/material.dart';

/// Keeps the subtree mounted, so a tab fade never destroys forms or caches.
class SelectionFade extends StatefulWidget {
  const SelectionFade({
    super.key,
    required this.selection,
    required this.child,
  });
  final Object selection;
  final Widget child;
  @override
  State<SelectionFade> createState() => _SelectionFadeState();
}

class _SelectionFadeState extends State<SelectionFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  @override
  void didUpdateWidget(covariant SelectionFade old) {
    super.didUpdateWidget(old);
    if (old.selection != widget.selection) {
      if (MediaQuery.disableAnimationsOf(context)) {
        controller.value = 1;
      } else {
        controller.forward(from: .45);
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: controller, child: widget.child);
}
