import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_colors.dart';
import '../../data/models/vehicle_model.dart';

/// Reusable interactive Express Coach seat layout map (`2+1` VIP or `2+2` Standard).
///
/// Supports three modes:
/// - **Tourist selection**: Pass [selectedSeats], [maxSelectable], and [onToggleSeat].
/// - **Admin live departure viewer**: Pass [bookedSeats], [blockedSeats], [isAdminMode] = `true`,
///   [onTapBookedSeat], and [onToggleBlockedSeat].
/// - **Vehicle layout preview**: Pass [isPreviewOnly] = `true` (or [onToggleBlockedSeat] to mark
///   default tour-guide blocked seats).
class ExpressSeatMap extends StatelessWidget {
  final String seatLayout; // '2+1' | '2+2'
  final int seatRows;
  final bool hasBackRowBench;
  final Map<String, int> bookedSeats;
  final List<String> blockedSeats;
  final List<String> selectedSeats;
  final int maxSelectable;
  final bool isAdminMode;
  final bool isPreviewOnly;
  final String? vehicleTitle;
  final ValueChanged<String>? onToggleSeat;
  final void Function(String seatCode, int bookingId)? onTapBookedSeat;
  final void Function(String seatCode, bool currentlyBlocked)?
  onToggleBlockedSeat;

  const ExpressSeatMap({
    super.key,
    required this.seatLayout,
    required this.seatRows,
    this.hasBackRowBench = false,
    this.bookedSeats = const {},
    this.blockedSeats = const [],
    this.selectedSeats = const [],
    this.maxSelectable = 1,
    this.isAdminMode = false,
    this.isPreviewOnly = false,
    this.vehicleTitle,
    this.onToggleSeat,
    this.onTapBookedSeat,
    this.onToggleBlockedSeat,
  });

  @override
  Widget build(BuildContext context) {
    final grid = VehicleModel.buildSeatGrid(
      seatLayout: seatLayout,
      seatRows: seatRows,
      hasBackRowBench: hasBackRowBench,
    );

    if (grid.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.subtleFill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            context.tr('booking.seatmap_empty'),
            style: TextStyle(color: context.textFaint, fontSize: 13),
          ),
        ),
      );
    }

    final blockedSet = blockedSeats.toSet();
    final selectedSet = selectedSeats.toSet();
    final totalSeats = grid.expand((r) => r).whereType<String>().length;
    final bookableSeats = grid
        .expand((r) => r)
        .whereType<String>()
        .where((c) => !blockedSet.contains(c))
        .length;
    final bookedCount = bookedSeats.keys
        .where((c) => !blockedSet.contains(c))
        .length
        .clamp(0, bookableSeats);
    final availableCount = (bookableSeats - bookedCount).clamp(
      0,
      bookableSeats,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header strip
          Row(
            children: [
              const Icon(
                Icons.directions_bus_filled_rounded,
                color: AppTheme.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicleTitle?.isNotEmpty == true
                          ? vehicleTitle!
                          : context.tr('booking.seatmap_default_title', {
                              'layout': seatLayout,
                            }),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: context.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      context.tr('booking.seatmap_summary', {
                        'layout': seatLayout,
                        'available': '$availableCount',
                        'bookable': '$bookableSeats',
                        'total': '$totalSeats',
                      }),
                      style: TextStyle(fontSize: 11, color: context.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Legend
          Wrap(
            spacing: 12,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              _LegendItem(
                color: context.surfaceColor,
                borderColor: AppTheme.primary,
                label: context.tr('booking.legend_available'),
              ),
              if (!isAdminMode && !isPreviewOnly)
                _LegendItem(
                  color: AppTheme.primary,
                  borderColor: AppTheme.primaryDark,
                  label: context.tr('booking.legend_selected'),
                ),
              _LegendItem(
                color: context.tintBg(Colors.red),
                borderColor: Colors.red.shade400,
                label: context.tr('booking.legend_booked'),
              ),
              _LegendItem(
                color: context.borderColor,
                borderColor: context.textFaint,
                label: context.tr('booking.legend_reserved'),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Coach Body Frame
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: seatLayout == VehicleModel.layout2Plus1 ? 310 : 370,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                decoration: BoxDecoration(
                  color: context.pageBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.borderColor, width: 1.5),
                ),
                child: Column(
                  children: [
                    // Bus Front Cabin (Door + Steering Wheel)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: context.tintBg(Colors.blueGrey),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: context.tintBorder(Colors.blueGrey),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.sensor_door_outlined,
                                size: 16,
                                color: context.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                context.tr('booking.seat_door'),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: context.textMuted,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            context.tr('booking.seat_front'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: context.textFaint,
                              letterSpacing: 1.1,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                context.tr('booking.seat_driver'),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: context.textMuted,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.album_outlined,
                                size: 17,
                                color: context.textMuted,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Seat Rows
                    ...grid.asMap().entries.map((entry) {
                      final row = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: row.map((seatCode) {
                            if (seatCode == null) {
                              return const SizedBox(width: 26);
                            }
                            final isBlocked = blockedSet.contains(seatCode);
                            final bookingId = bookedSeats[seatCode];
                            final isBooked =
                                !isBlocked &&
                                bookingId != null &&
                                bookingId != 0;
                            final isSelected = selectedSet.contains(seatCode);

                            return Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: _SeatTile(
                                  seatCode: seatCode,
                                  isBooked: isBooked,
                                  isBlocked: isBlocked,
                                  isSelected: isSelected,
                                  isAdminMode: isAdminMode,
                                  onTap: _resolveSeatTap(
                                    seatCode: seatCode,
                                    isBooked: isBooked,
                                    bookingId: bookingId,
                                    isBlocked: isBlocked,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),

          // Selection summary footer (tourist mode)
          if (!isAdminMode && !isPreviewOnly) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: selectedSeats.length == maxSelectable
                    ? context.tintBg(Colors.green)
                    : context.tintBg(Colors.amber),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selectedSeats.length == maxSelectable
                      ? context.tintBorder(Colors.green)
                      : context.tintBorder(Colors.amber),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    selectedSeats.length == maxSelectable
                        ? Icons.check_circle_outline
                        : Icons.event_seat_outlined,
                    size: 18,
                    color: selectedSeats.length == maxSelectable
                        ? const Color(0xFF028A66)
                        : Colors.orange.shade800,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      selectedSeats.isEmpty
                          ? context.tr('booking.seatmap_tap', {
                              'max': '$maxSelectable',
                            })
                          : context.tr('booking.seatmap_selected', {
                              'count': '${selectedSeats.length}',
                              'max': '$maxSelectable',
                              'seats': selectedSeats.join(', '),
                            }),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selectedSeats.length == maxSelectable
                            ? context.tintText(Colors.green)
                            : context.tintText(Colors.brown),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  VoidCallback? _resolveSeatTap({
    required String seatCode,
    required bool isBooked,
    required int? bookingId,
    required bool isBlocked,
  }) {
    if (isPreviewOnly && onToggleBlockedSeat == null) return null;

    if (isAdminMode) {
      if (isBooked && bookingId != null && onTapBookedSeat != null) {
        return () => onTapBookedSeat!(seatCode, bookingId);
      }
      if (!isBooked && onToggleBlockedSeat != null) {
        return () => onToggleBlockedSeat!(seatCode, isBlocked);
      }
      return null;
    }

    if (onToggleBlockedSeat != null && isPreviewOnly) {
      return () => onToggleBlockedSeat!(seatCode, isBlocked);
    }

    // Tourist mode: can only toggle non-booked, non-blocked seats
    if (isBooked || isBlocked || onToggleSeat == null) return null;
    return () => onToggleSeat!(seatCode);
  }
}

class _SeatTile extends StatelessWidget {
  final String seatCode;
  final bool isBooked;
  final bool isBlocked;
  final bool isSelected;
  final bool isAdminMode;
  final VoidCallback? onTap;

  const _SeatTile({
    required this.seatCode,
    required this.isBooked,
    required this.isBlocked,
    required this.isSelected,
    required this.isAdminMode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color borderColor;
    Color textColor;

    if (isBlocked) {
      bgColor = context.borderColor;
      borderColor = context.textFaint;
      textColor = context.textMuted;
    } else if (isBooked) {
      bgColor = context.tintBg(Colors.red);
      borderColor = Colors.red.shade400;
      textColor = context.tintText(Colors.red);
    } else if (isSelected) {
      bgColor = AppTheme.primary;
      borderColor = AppTheme.primaryDark;
      textColor = Colors.white;
    } else {
      bgColor = context.surfaceColor;
      borderColor = AppTheme.primary.withAlpha(140);
      textColor = context.isDark ? context.textPrimary : AppTheme.primaryDark;
    }

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: borderColor, width: isSelected ? 1.8 : 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 40,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isBlocked)
                Icon(Icons.lock_outline, size: 12, color: textColor)
              else if (isBooked && isAdminMode)
                Icon(Icons.person, size: 12, color: textColor),
              Text(
                seatCode,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final Color borderColor;
  final String label;

  const _LegendItem({
    required this.color,
    required this.borderColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor, width: 1.3),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 11, color: context.textMuted)),
      ],
    );
  }
}
