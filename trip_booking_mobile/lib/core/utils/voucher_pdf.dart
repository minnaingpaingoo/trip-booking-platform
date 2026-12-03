import 'package:flutter/foundation.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/models/booking_model.dart';
import '../../data/models/home_config_model.dart';
import 'formatters.dart';

/// Builds a printable / shareable PDF for a booking voucher.
class VoucherPdf {
  VoucherPdf._();

  static const PdfColor _primary = PdfColor.fromInt(0xFF1565C0);
  static const PdfColor _grey = PdfColor.fromInt(0xFF616161);
  static const PdfColor _lightGrey = PdfColor.fromInt(0xFFEEEEEE);

  /// File name used when saving / sharing, e.g. `Voucher_BK12.pdf`.
  static String fileName(BookingModel booking) => 'Voucher_BK${booking.id}.pdf';

  /// Builds the voucher PDF and returns its bytes.
  static Future<Uint8List> build(
    BookingModel booking,
    HomeConfigModel agency,
  ) async {
    // Try to load Unicode fonts (supports Myanmar names). If the device is
    // offline the standard PDF fonts are used instead.
    pw.ThemeData? theme;
    try {
      final base = await PdfGoogleFonts.notoSansRegular();
      final bold = await PdfGoogleFonts.notoSansBold();
      final myanmar = await PdfGoogleFonts.notoSansMyanmarRegular();
      theme = pw.ThemeData.withFont(
        base: base,
        bold: bold,
        fontFallback: [myanmar],
      );
    } catch (e) {
      debugPrint('[VoucherPdf] Unicode fonts unavailable, using defaults: $e');
    }

    final doc = pw.Document(
      title: 'Booking Voucher #BK${booking.id}',
      author: agency.agencyName,
    );

    final rows = <List<String>>[
      ['Tourist Name', booking.name],
      ['Phone', booking.phone],
      ['Email', booking.email],
      ['Tour Package', booking.packageName],
      ['Departure Date', Formatters.formatDateString(booking.departureDate)],
      ['Return Date', Formatters.formatDateString(booking.arrivalDate)],
      ['Tourists', '${booking.quantity} Person(s)'],
      if (booking.hasVehicle) ['Transport', booking.vehicleName!],
      if (booking.hasSelectedSeats)
        ['Express Seat(s)', booking.formattedSeats],
      if (booking.hasHotel)
        [
          'Hotel',
          '${booking.hotelName}${booking.hotelRoomType != null ? ' (${booking.hotelRoomType})' : ''}',
        ],
      if (booking.paymentMethod != null && booking.paymentMethod!.isNotEmpty)
        ['Payment Method', booking.paymentMethod!],
      ['Package Price', Formatters.formatCurrency(booking.price)],
      if (booking.carPrice > 0)
        ['Vehicle Price', Formatters.formatCurrency(booking.carPrice)],
      if (booking.hotelPrice > 0)
        ['Hotel Upgrade', '+${Formatters.formatCurrency(booking.hotelPrice)}'],
      if (booking.isAdvance) ...[
        ['Payment Plan', 'Advance Deposit + Balance'],
        ['Deposit', Formatters.formatCurrency(booking.advanceAmount)],
        ['Amount Paid', Formatters.formatCurrency(booking.paidAmount)],
        [
          'Balance Remaining',
          Formatters.formatCurrency(booking.remainingBalance),
        ],
        if (!booking.isFullyPaid && booking.balanceDueDate != null)
          [
            'Balance Due Date',
            Formatters.formatDateString(booking.balanceDueDate),
          ],
      ],
    ];

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          theme: theme,
        ),
        build: (context) => [
          // Agency header
          pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  agency.agencyName.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                    color: _primary,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  agency.agencyAddress,
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 10, color: _grey),
                ),
                pw.Text(
                  'Phone: ${agency.agencyPhone} | Email: ${agency.agencyEmail}',
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 10, color: _grey),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Divider(color: _primary, thickness: 1.5),
          pw.SizedBox(height: 8),

          pw.Center(
            child: pw.Text(
              'BOOKING VOUCHER',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ),
          pw.SizedBox(height: 14),

          // Booking ID + status
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Booking ID: #BK${booking.id}',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: pw.BoxDecoration(
                  color: booking.isConfirmed
                      ? const PdfColor.fromInt(0xFFE0F7EF)
                      : _lightGrey,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Text(
                  booking.statusText,
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: booking.isConfirmed
                        ? const PdfColor.fromInt(0xFF028A66)
                        : _grey,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          if (booking.bookingDate.isNotEmpty)
            pw.Text(
              'Booked on: ${Formatters.formatDateString(booking.bookingDate)}',
              style: const pw.TextStyle(fontSize: 9, color: _grey),
            ),
          pw.SizedBox(height: 12),

          // Details table
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _lightGrey),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              children: [
                for (var i = 0; i < rows.length; i++)
                  pw.Container(
                    color: i.isEven ? PdfColors.white : const PdfColor.fromInt(0xFFFAFAFA),
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.SizedBox(
                          width: 130,
                          child: pw.Text(
                            rows[i][0],
                            style: const pw.TextStyle(
                              fontSize: 10.5,
                              color: _grey,
                            ),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Text(
                            rows[i][1],
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(
                              fontSize: 10.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                pw.Container(
                  color: const PdfColor.fromInt(0xFFE3F2FD),
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Total Amount',
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        Formatters.formatCurrency(booking.totalPrice),
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                          color: _primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // QR + notes
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                width: 90,
                height: 90,
                child: pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data:
                      'BK${booking.id}|${booking.name}|${booking.packageName}|${booking.departureDate}|${booking.quantity}',
                  drawText: false,
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Important Notes',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '- Please present this voucher (printed or on your phone) on your departure date.',
                      style: const pw.TextStyle(fontSize: 9.5, color: _grey),
                    ),
                    pw.Text(
                      '- Keep your Booking ID for any inquiries with our office.',
                      style: const pw.TextStyle(fontSize: 9.5, color: _grey),
                    ),
                    pw.Text(
                      '- Contact us: ${agency.agencyPhone} / ${agency.agencyEmail}',
                      style: const pw.TextStyle(fontSize: 9.5, color: _grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 24),
          pw.Center(
            child: pw.Text(
              'Thank you for booking with ${agency.agencyName}!',
              style: pw.TextStyle(
                fontSize: 10,
                fontStyle: pw.FontStyle.italic,
                color: _grey,
              ),
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  /// Builds the PDF and opens the platform save / share dialog
  /// (download on web, share sheet with "Save to Files" on mobile).
  static Future<void> saveOrShare(
    BookingModel booking,
    HomeConfigModel agency,
  ) async {
    final bytes = await build(booking, agency);
    await Printing.sharePdf(bytes: bytes, filename: fileName(booking));
  }
}
