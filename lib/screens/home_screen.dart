import 'package:flutter/material.dart';
import 'package:scbr/screens/main_screen/main_screen.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static Route route() {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => const HomePage(),
      transitionDuration:
          const Duration(milliseconds: 100), // Faster transition
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: child,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return const MainScreen();
  }
}
