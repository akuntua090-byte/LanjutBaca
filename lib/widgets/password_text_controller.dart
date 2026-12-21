import 'package:flutter/material.dart';

/// Visually masks password characters with bullets while keeping Android's
/// default keyboard (LatinIme) at the exact same height as normal text fields
/// instead of switching Gboard into the taller 5-row PasswordIme layout.
class PasswordTextController extends TextEditingController {
  PasswordTextController({super.text});

  bool _obscure = true;

  bool get obscure => _obscure;

  set obscure(bool value) {
    if (_obscure == value) return;
    _obscure = value;
    notifyListeners();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (!_obscure) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    return TextSpan(
      style: style,
      text: '•' * text.length,
    );
  }
}
