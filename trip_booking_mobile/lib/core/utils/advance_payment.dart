import 'package:intl/intl.dart';

import '../../data/models/home_config_model.dart';
import '../../data/models/package_model.dart';

/// Resolved advance-payment (deposit) rule for a booking.
///
/// Deposit is a **fixed amount**. A package can override the global value:
/// - `package.advanceAmount == null` -> use the global setting (if enabled)
/// - `package.advanceAmount == 0`    -> advance payment disabled for the package
/// - `package.advanceAmount > 0`     -> use this fixed amount for the package
class AdvancePaymentRule {
  final int amount;
  final int balanceDueDaysBefore;

  const AdvancePaymentRule({
    required this.amount,
    required this.balanceDueDaysBefore,
  });

  /// Returns the rule that applies, or `null` when advance payment is not
  /// available for [package] / [totalPrice].
  static AdvancePaymentRule? resolve({
    required PackageModel package,
    required HomeConfigModel config,
    required int totalPrice,
  }) {
    final override = package.advanceAmount;
    int amount;
    if (override != null) {
      amount = override; // 0 = disabled, > 0 = explicit per-package deposit
    } else {
      amount = config.advancePaymentEnabled ? config.advanceAmount : 0;
    }

    // Deposit must be positive and smaller than the total (otherwise it's
    // just a full payment).
    if (amount <= 0 || amount >= totalPrice) return null;

    return AdvancePaymentRule(
      amount: amount,
      balanceDueDaysBefore: config.balanceDueDaysBefore,
    );
  }

  int balanceFor(int totalPrice) => (totalPrice - amount).clamp(0, totalPrice);

  /// Balance due date = departure - N days (never earlier than today).
  /// Returned as `yyyy-MM-dd`.
  String balanceDueDateFor(DateTime departure, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    var due = DateTime(departure.year, departure.month, departure.day)
        .subtract(Duration(days: balanceDueDaysBefore));
    if (due.isBefore(today)) due = today;
    return DateFormat('yyyy-MM-dd').format(due);
  }
}
