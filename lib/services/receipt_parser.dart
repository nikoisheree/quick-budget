import '../models/expense.dart';

class ParsedReceipt {
  const ParsedReceipt({
    required this.amount,
    required this.category,
    required this.paymentMethod,
    required this.note,
  });

  final double amount;
  final ExpenseCategory category;
  final String paymentMethod;
  final String note;
}

class ReceiptParser {
  static final RegExp _currencyAmountPattern = RegExp(
    r'(?:RM|MYR|USD|US\$|SGD|S\$|EUR|€|\$)\s*(\d{1,3}(?:,\d{3})*(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  static final RegExp _labeledAmountPattern = RegExp(
    r'(?:total|amount|paid|charged|grand\s*total|sum)\s*[:=-]?\s*(\d{1,3}(?:,\d{3})*(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  static final RegExp _decimalPattern = RegExp(r'\b(\d+\.\d{2})\b');

  static ParsedReceipt? parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    double? amount = _extractAmount(trimmed, _currencyAmountPattern);
    amount ??= _extractAmount(trimmed, _labeledAmountPattern);
    amount ??= _extractAmount(trimmed, _decimalPattern);
    if (amount == null || !amount.isFinite || amount <= 0 || amount > 1000000) {
      return null;
    }

    final lower = trimmed.toLowerCase();
    final category = _guessCategory(lower);
    final paymentMethod = _guessPaymentMethod(lower);
    final note = _extractNote(trimmed, category);

    return ParsedReceipt(
      amount: amount,
      category: category,
      paymentMethod: paymentMethod,
      note: note,
    );
  }

  static double? _extractAmount(String input, RegExp pattern) {
    final matches = pattern.allMatches(input).toList();
    if (matches.isEmpty) return null;
    final rawNum = matches.last.group(1)?.replaceAll(',', '');
    if (rawNum == null) return null;
    final value = double.tryParse(rawNum);
    if (value == null || !value.isFinite || value <= 0) return null;
    return value;
  }

  static ExpenseCategory _guessCategory(String lower) {
    if (_containsAny(lower, [
      'coffee',
      'latte',
      'espresso',
      'zus',
      'starbucks',
      'kopi',
      'tealive',
      'cafe',
      'tea',
      'boba',
    ])) {
      return ExpenseCategory.coffee;
    }
    if (_containsAny(lower, [
      'petronas',
      'shell',
      'petron',
      'caltex',
      'bhp',
      'fuel',
      'petrol',
      'diesel',
    ])) {
      return ExpenseCategory.fuel;
    }
    if (_containsAny(lower, [
      'grab',
      'mrt',
      'lrt',
      'ktm',
      'rapid',
      'toll',
      'parking',
      'rfid',
      'uber',
      'bus',
      'train',
    ])) {
      return ExpenseCategory.transport;
    }
    if (_containsAny(lower, [
      'grocer',
      'lotus',
      'mydin',
      'jaya',
      'village grocer',
      'giant',
      'aeon',
      'supermarket',
      '99 speedmart',
      'speedmart',
      'mart',
    ])) {
      return ExpenseCategory.groceries;
    }
    if (_containsAny(lower, [
      'electric',
      'tnb',
      'water',
      'internet',
      'unifi',
      'maxis',
      'celcom',
      'digi',
      'rent',
      'insurance',
      'bill',
      'subscription',
    ])) {
      return ExpenseCategory.bills;
    }
    if (_containsAny(lower, [
      'clinic',
      'pharmacy',
      'hospital',
      'watson',
      'guardian',
      'medicine',
      'health',
      'doctor',
      'dental',
    ])) {
      return ExpenseCategory.health;
    }
    if (_containsAny(lower, [
      'shopee',
      'lazada',
      'uniqlo',
      'h&m',
      'ikea',
      'mall',
      'shopping',
      'order',
      'store',
    ])) {
      return ExpenseCategory.shopping;
    }
    if (_containsAny(lower, [
      'food',
      'lunch',
      'dinner',
      'breakfast',
      'nasi',
      'mamak',
      'kfc',
      'mcd',
      'restaurant',
      'bakery',
      'burger',
      'pizza',
      'meal',
    ])) {
      return ExpenseCategory.food;
    }
    return ExpenseCategory.other;
  }

  static String _guessPaymentMethod(String lower) {
    if (_containsAny(lower, ['duitnow', 'qr', 'paynow', 'qris', 'scan & pay'])) {
      return 'QR';
    }
    if (_containsAny(lower, [
      'tng',
      "touch 'n go",
      'ewallet',
      'e-wallet',
      'grabpay',
      'boost',
      'shopeepay',
      'mae',
    ])) {
      return 'eWallet';
    }
    if (_containsAny(lower, [
      'visa',
      'mastercard',
      'debit',
      'credit',
      'card',
      'paywave',
      'google pay',
      'apple pay',
    ])) {
      return 'Card';
    }
    return 'Cash';
  }

  static String _extractNote(String trimmed, ExpenseCategory category) {
    final firstLine = trimmed
        .split(RegExp(r'\r?\n'))
        .map((line) => line.replaceAll(RegExp(r'\s+'), ' ').trim())
        .firstWhere((line) => line.isNotEmpty, orElse: () => '');
    if (firstLine.isEmpty) return category.label;
    return firstLine.length > 60 ? firstLine.substring(0, 60).trim() : firstLine;
  }

  static bool _containsAny(String text, List<String> keywords) {
    for (final k in keywords) {
      if (text.contains(k)) return true;
    }
    return false;
  }
}
