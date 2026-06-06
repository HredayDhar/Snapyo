import 'dart:async';

import 'package:flutter/material.dart';
import 'package:snapyo/core/models/suggestion.dart';

class SuggestionBanner extends StatefulWidget {
  final List<Suggestion> suggestions;

  const SuggestionBanner({super.key, required this.suggestions});

  @override
  State<SuggestionBanner> createState() => _SuggestionBannerState();
}

class _SuggestionBannerState extends State<SuggestionBanner> {
  bool _visible = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _updateVisibility();
  }

  @override
  void didUpdateWidget(covariant SuggestionBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.suggestions != oldWidget.suggestions) {
      _updateVisibility();
    }
  }

  void _updateVisibility() {
    _timer?.cancel();
    setState(() {
      _visible = widget.suggestions.isNotEmpty;
    });
    if (widget.suggestions.isNotEmpty) {
      _timer = Timer(const Duration(seconds: 4), () {
        if (mounted) {
          setState(() {
            _visible = false;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final suggestion = widget.suggestions.isNotEmpty
        ? widget.suggestions.first
        : null;
    return AnimatedSlide(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      offset: _visible ? Offset.zero : const Offset(0, 1),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: _visible ? 1 : 0,
        child: suggestion == null
            ? const SizedBox.shrink()
            : Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      suggestion.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      suggestion.message,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
