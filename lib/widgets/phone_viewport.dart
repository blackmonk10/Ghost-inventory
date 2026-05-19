import 'package:flutter/material.dart';

const double kPhoneMaxWidth = 430;

class PhoneViewport extends StatelessWidget {
  const PhoneViewport({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= kPhoneMaxWidth) {
          return child;
        }

        return ColoredBox(
          color: const Color(0xFFEFF2F5),
          child: Center(
            child: SizedBox(
              width: kPhoneMaxWidth,
              height: constraints.maxHeight,
              child: ClipRect(child: child),
            ),
          ),
        );
      },
    );
  }
}
