import 'package:flutter/material.dart';

class MatchScoreRing extends StatelessWidget {
  final double score;

  const MatchScoreRing({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white70, width: 3),
      ),
      alignment: Alignment.center,
      child: Text(
        '${score.toStringAsFixed(0)}%',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
