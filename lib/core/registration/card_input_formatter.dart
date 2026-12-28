import 'package:flutter/services.dart';
import 'package:gatewan/core/registration/card_number.dart';

/// Formats the card number while the user types: groups of four with a dash
/// (space when shorter than eight digits). Only digits are stored.
class CardNumberInputFormatter extends TextInputFormatter {
  const CardNumberInputFormatter({this.maxDigits = maxCardDigits});

  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = rawCardDigits(newValue.text, maxDigits: maxDigits);
    final formatted = formatCardForDisplay(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
