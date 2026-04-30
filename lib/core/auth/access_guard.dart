import 'package:flutter/material.dart';

class AccessGuard extends StatelessWidget {
  final bool allowed;
  final Widget child;

  const AccessGuard({
    super.key,
    required this.allowed,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (allowed) return child;

    return const Scaffold(
      body: Center(
        child: Text(
          'You do not have permission to access this page.',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}