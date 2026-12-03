import 'package:flutter/material.dart';

import '../../data/models/booking_model.dart';
import 'app_strings.dart';

/// Localized labels for values that the data models expose as English text.

/// Booking status label (Pending / Confirmed / Cancelled ...), customer view.
String bookingStatusLabel(BuildContext context, BookingModel booking) {
  switch (booking.status) {
    case 0:
      return context.tr('status.pending');
    case 1:
      return context.tr('status.confirmed');
    case 2:
      return booking.cancelBy == 'u'
          ? context.tr('status.cancelled_you')
          : context.tr('status.cancelled_agency');
    default:
      return context.tr('status.unknown');
  }
}

/// Advance-payment status label, or `null` for full-payment bookings.
String? paymentStatusLabel(BuildContext context, BookingModel booking) {
  if (!booking.isAdvance) return null;
  if (booking.isCancelled) return context.tr('pay.advance_booking');
  if (booking.isFullyPaid) return context.tr('pay.fully_paid');
  if (booking.isDepositPaid) {
    return booking.isBalanceOverdue
        ? context.tr('pay.balance_overdue')
        : context.tr('pay.deposit_paid');
  }
  return context.tr('pay.deposit_pending');
}
