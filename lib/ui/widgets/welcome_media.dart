import 'package:flutter/material.dart';

class WelcomeMedia extends StatelessWidget {
  const WelcomeMedia({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('welcome-media'),
      width: 560,
      height: 280,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFF003B5C), Color(0xFF00131F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.play_circle_outline, size: 72, color: Colors.cyanAccent),
            SizedBox(height: 12),
            Text(
              'Video sambutan',
              style: TextStyle(fontSize: 18, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}
