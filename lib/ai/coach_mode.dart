enum CoachMode { portrait, linkedIn, travel, product }

extension CoachModeLabel on CoachMode {
  String get label {
    switch (this) {
      case CoachMode.portrait:
        return 'Portrait';
      case CoachMode.linkedIn:
        return 'LinkedIn';
      case CoachMode.travel:
        return 'Travel';
      case CoachMode.product:
        return 'Product';
    }
  }
}
