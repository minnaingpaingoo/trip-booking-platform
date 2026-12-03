import 'package:flutter_test/flutter_test.dart';
import 'package:trip_booking_mobile/core/utils/advance_payment.dart';
import 'package:trip_booking_mobile/data/models/booking_model.dart';
import 'package:trip_booking_mobile/data/models/home_config_model.dart';
import 'package:trip_booking_mobile/data/models/package_model.dart';

PackageModel _pkg({int? advanceAmount}) => PackageModel(
      id: 1,
      name: 'Test Package',
      categoryId: 1,
      subcategoryId: 1,
      price: 200000,
      detail: 'detail',
      noOfDays: 3,
      advanceAmount: advanceAmount,
    );

BookingModel _booking({
  String paymentType = 'advance',
  int advance = 50000,
  int paid = 0,
  int status = 0,
  String? due,
}) =>
    BookingModel(
      id: 7,
      name: 'Tester',
      email: 't@example.com',
      phone: '0911111111',
      packageId: 1,
      packageName: 'Test Package',
      price: 200000,
      quantity: 1,
      totalPrice: 200000,
      departureDate: '2030-01-10',
      arrivalDate: '2030-01-12',
      bookingDate: '2029-12-01 10:00:00',
      status: status,
      paymentType: paymentType,
      advanceAmount: advance,
      paidAmount: paid,
      balanceDueDate: due,
    );

void main() {
  group('AdvancePaymentRule.resolve', () {
    final enabled = HomeConfigModel.defaults().copyWith(
      advancePaymentEnabled: true,
      advanceAmount: 50000,
      balanceDueDaysBefore: 7,
    );
    final disabled = HomeConfigModel.defaults();

    test('uses the global fixed amount when enabled and package has no override', () {
      final rule = AdvancePaymentRule.resolve(
        package: _pkg(),
        config: enabled,
        totalPrice: 200000,
      );
      expect(rule, isNotNull);
      expect(rule!.amount, 50000);
      expect(rule.balanceFor(200000), 150000);
    });

    test('is not offered when global advance is off and package has no override', () {
      expect(
        AdvancePaymentRule.resolve(
          package: _pkg(),
          config: disabled,
          totalPrice: 200000,
        ),
        isNull,
      );
    });

    test('package amount overrides the global amount (even if global is off)', () {
      final rule = AdvancePaymentRule.resolve(
        package: _pkg(advanceAmount: 80000),
        config: disabled,
        totalPrice: 200000,
      );
      expect(rule?.amount, 80000);
    });

    test('package amount 0 disables advance payment', () {
      expect(
        AdvancePaymentRule.resolve(
          package: _pkg(advanceAmount: 0),
          config: enabled,
          totalPrice: 200000,
        ),
        isNull,
      );
    });

    test('not offered when deposit is not smaller than the total', () {
      expect(
        AdvancePaymentRule.resolve(
          package: _pkg(advanceAmount: 200000),
          config: enabled,
          totalPrice: 200000,
        ),
        isNull,
      );
    });

    test('balance due date is departure minus N days, never before today', () {
      const rule = AdvancePaymentRule(amount: 50000, balanceDueDaysBefore: 7);
      expect(
        rule.balanceDueDateFor(
          DateTime(2030, 1, 20),
          now: DateTime(2030, 1, 1),
        ),
        '2030-01-13',
      );
      expect(
        rule.balanceDueDateFor(
          DateTime(2030, 1, 3),
          now: DateTime(2030, 1, 1),
        ),
        '2030-01-01',
      );
    });
  });

  group('BookingModel advance payment', () {
    test('full-payment bookings are unaffected', () {
      final b = _booking(paymentType: 'full', advance: 0, status: 1);
      expect(b.isAdvance, isFalse);
      expect(b.amountDueNow, 200000);
      expect(b.isFullyPaid, isTrue);
      expect(b.paymentStatusText, isNull);
      expect(b.isBalanceOverdue, isFalse);
    });

    test('pending advance booking asks for the deposit only', () {
      final b = _booking(due: '2030-01-03');
      expect(b.isAdvance, isTrue);
      expect(b.amountDueNow, 50000);
      expect(b.balanceAfterDeposit, 150000);
      expect(b.paymentStatusText, 'Deposit Pending');
      expect(b.isFullyPaid, isFalse);
    });

    test('deposit paid then fully paid', () {
      final deposit = _booking(status: 1, paid: 50000, due: '2030-01-03');
      expect(deposit.isDepositPaid, isTrue);
      expect(deposit.remainingBalance, 150000);
      expect(deposit.paymentStatusText, 'Deposit Paid');

      final full = deposit.copyWith(paidAmount: 200000);
      expect(full.isFullyPaid, isTrue);
      expect(full.remainingBalance, 0);
      expect(full.paymentStatusText, 'Fully Paid');
    });

    test('confirmed booking with unpaid balance past due date is overdue', () {
      final b = _booking(status: 1, paid: 50000, due: '2000-01-01');
      expect(b.isBalanceOverdue, isTrue);
      expect(b.paymentStatusText, 'Balance Overdue');
    });

    test('json round trip keeps advance fields and old docs default to full', () {
      final b = _booking(status: 1, paid: 50000, due: '2030-01-03')
          .copyWith(balanceSlipUrl: 'https://example.com/slip.jpg');
      final restored = BookingModel.fromJson(b.toJson());
      expect(restored.paymentType, 'advance');
      expect(restored.advanceAmount, 50000);
      expect(restored.paidAmount, 50000);
      expect(restored.balanceDueDate, '2030-01-03');
      expect(restored.hasBalanceSlip, isTrue);

      final legacy = BookingModel.fromJson({
        'id': 1,
        'name': 'Old',
        'total_price': 100000,
        'status': 1,
      });
      expect(legacy.isAdvance, isFalse);
      expect(legacy.isFullyPaid, isTrue);
    });
  });

  group('PackageModel advanceAmount', () {
    test('null, zero and positive values are preserved through json', () {
      expect(PackageModel.fromJson(_pkg().toJson()).advanceAmount, isNull);
      expect(
        PackageModel.fromJson(_pkg(advanceAmount: 0).toJson()).advanceAmount,
        0,
      );
      expect(
        PackageModel.fromJson(_pkg(advanceAmount: 30000).toJson())
            .advanceAmount,
        30000,
      );
    });

    test('copyWith can clear the override', () {
      final cleared = _pkg(advanceAmount: 30000).copyWith(clearAdvanceAmount: true);
      expect(cleared.advanceAmount, isNull);
    });
  });
}
