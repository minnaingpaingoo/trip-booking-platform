import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/advance_payment.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/models/car_price_model.dart';
import '../../../data/models/home_config_model.dart';
import '../../../data/models/hotel_model.dart';
import '../../../data/models/package_model.dart';
import '../../../data/models/trip_date_model.dart';
import '../../../state/providers.dart';
import '../../widgets/express_seat_map.dart';
import '../auth/login_screen.dart';
import 'booking_review_screen.dart';

class BookingScreen extends ConsumerStatefulWidget {
  static const int maxTourists = 5;
  static const int familyTourMinLeadDays = 3;
  static const int proboxMaxTourists = 4;
  static const int hiaceMaxTourists = 8;
  static const int coachMaxTourists = 25;

  /// Earliest selectable departure date for Family Tours (Today + 3 days).
  static DateTime earliestFamilyDepartureDate([DateTime? now]) {
    final base = now ?? DateTime.now();
    final today = DateTime(base.year, base.month, base.day);
    return today.add(const Duration(days: familyTourMinLeadDays));
  }

  /// Pure pricing helper for unit testing and checkout consistency.
  static int calculateTotalPrice({
    required int packagePrice,
    required int touristCount,
    int vehiclePrice = 0,
    int hotelExtraPricePerPerson = 0,
  }) {
    final base = packagePrice * touristCount;
    final hotel = hotelExtraPricePerPerson > 0
        ? hotelExtraPricePerPerson * touristCount
        : 0;
    return base + vehiclePrice + hotel;
  }

  final PackageModel package;

  const BookingScreen({super.key, required this.package});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  final TextEditingController _commentController = TextEditingController();

  DateTime? _selectedDepartureDate;
  int? _selectedTripDateId;
  int _touristCount = 1;
  int _selectedVehicleIndex = 0;
  int _selectedCarPrice = 0;
  String _selectedCarName = 'Probox / Sedan';

  CarPriceModel? _carPrices;
  List<TripDateModel> _scheduledDates = [];
  List<HotelModel> _availableHotels = [];
  HotelModel? _selectedHotel;
  final List<String> _selectedSeats = [];

  bool _isLoadingOptions = true;
  bool _isSubmitting = false;

  int _effectiveMaxTouristsFor(TripDateModel? activeTripDate) {
    if (widget.package.isFamilyTour && _carPrices != null) {
      switch (_selectedVehicleIndex) {
        case 0:
          return BookingScreen.proboxMaxTourists;
        case 1:
          return BookingScreen.hiaceMaxTourists;
        case 2:
          return BookingScreen.coachMaxTourists;
        default:
          return BookingScreen.proboxMaxTourists;
      }
    }
    if (!widget.package.isFamilyTour &&
        activeTripDate != null &&
        activeTripDate.hasExpressSeatMap) {
      final avail = activeTripDate.availableSeatCount;
      if (avail <= 0) return 0;
      return avail < BookingScreen.maxTourists
          ? avail
          : BookingScreen.maxTourists;
    }
    return BookingScreen.maxTourists;
  }

  @override
  void initState() {
    super.initState();
    final authRepo = ref.read(authRepositoryProvider);
    final user = authRepo.getUserProfile();

    _nameController = TextEditingController(text: user['name']);
    _phoneController = TextEditingController(text: user['phone']);
    _emailController = TextEditingController(text: user['email']);

    _loadOptions();
  }

  Future<void> _loadOptions() async {
    final pkgRepo = ref.read(packageRepositoryProvider);

    final hotelsFuture = pkgRepo.getHotelsForPackage(widget.package);

    if (widget.package.isFamilyTour) {
      _carPrices = await pkgRepo.getCarPrice(widget.package.id);
      if (_carPrices != null) {
        _selectedVehicleIndex = 0;
        _selectedCarPrice = _carPrices!.car1Price;
        _selectedCarName = 'Probox / Sedan';
        final maxPax = _effectiveMaxTouristsFor(null);
        if (_touristCount > maxPax) {
          _touristCount = maxPax;
        }
      }
      // Family tours require at least 3 days advance notice (Today + 3 days)
      _selectedDepartureDate = BookingScreen.earliestFamilyDepartureDate();
    } else {
      _scheduledDates = await pkgRepo.getTripDates(widget.package.id);
      if (_scheduledDates.isNotEmpty) {
        final preferred = _scheduledDates.firstWhere(
          (d) => !d.hasExpressSeatMap || d.availableSeatCount > 0,
          orElse: () => _scheduledDates.first,
        );
        _selectedTripDateId = preferred.id;
        _selectedDepartureDate = DateTime.tryParse(preferred.departureDate);
      }
    }

    _availableHotels = await hotelsFuture;
    if (_availableHotels.isNotEmpty) {
      _selectedHotel = _availableHotels.first;
    }

    if (mounted) {
      setState(() => _isLoadingOptions = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  int get _hotelTotalPrice =>
      _selectedHotel?.totalUpgradePrice(_touristCount) ?? 0;

  int get _calculatedTotalPrice => BookingScreen.calculateTotalPrice(
    packagePrice: widget.package.price,
    touristCount: _touristCount,
    vehiclePrice: widget.package.isFamilyTour ? _selectedCarPrice : 0,
    hotelExtraPricePerPerson: _selectedHotel?.extraPrice ?? 0,
  );

  DateTime? get _calculatedArrivalDate {
    if (_selectedDepartureDate == null) return null;
    return _selectedDepartureDate!.add(
      Duration(days: widget.package.noOfDays - 1),
    );
  }

  void _toggleExpressSeat(String seatCode, TripDateModel activeTripDate) {
    if (!activeTripDate.isSeatAvailable(seatCode)) return;

    setState(() {
      if (_selectedSeats.contains(seatCode)) {
        _selectedSeats.remove(seatCode);
        return;
      }

      if (_touristCount == 1) {
        // Convenient 1-tap switch when booking for 1 tourist
        _selectedSeats
          ..clear()
          ..add(seatCode);
        return;
      }

      if (_selectedSeats.length >= _touristCount) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr('booking.seats_already_selected', {
                'count': '$_touristCount',
              }),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }

      _selectedSeats.add(seatCode);
      _selectedSeats.sort();
    });
  }

  Future<void> _submitBooking(TripDateModel? activeTripDate) async {
    if (!_formKey.currentState!.validate()) return;

    final maxAllowed = _effectiveMaxTouristsFor(activeTripDate);
    if (maxAllowed <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('booking.sold_out_snack')),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_touristCount < 1 || _touristCount > maxAllowed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.package.isFamilyTour && _carPrices != null
                ? context.tr('booking.tourists_between_vehicle', {
                    'max': '$maxAllowed',
                    'vehicle': _selectedCarName,
                  })
                : context.tr('booking.tourists_between', {
                    'max': '$maxAllowed',
                  }),
          ),
        ),
      );
      return;
    }

    if (_selectedDepartureDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('booking.select_departure_snack'))),
      );
      return;
    }

    if (widget.package.isFamilyTour) {
      final minDate = BookingScreen.earliestFamilyDepartureDate();
      final chosenDate = DateTime(
        _selectedDepartureDate!.year,
        _selectedDepartureDate!.month,
        _selectedDepartureDate!.day,
      );
      if (chosenDate.isBefore(minDate)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr('booking.family_min_date', {
                'date': Formatters.formatDate(minDate),
              }),
            ),
          ),
        );
        return;
      }
    }

    // Validate Express Seat Selection on scheduled Express departures
    final requiresSeatSelection =
        !widget.package.isFamilyTour &&
        activeTripDate != null &&
        activeTripDate.hasExpressSeatMap;
    if (requiresSeatSelection) {
      final validSelected = _selectedSeats
          .where((s) => activeTripDate.isSeatAvailable(s))
          .toList();
      if (validSelected.length != _selectedSeats.length) {
        setState(() {
          _selectedSeats
            ..clear()
            ..addAll(validSelected);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('booking.seat_taken')),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      if (_selectedSeats.length != _touristCount) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr('booking.select_exact_seats', {
                'count': '$_touristCount',
              }),
            ),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);

    final df = DateFormat('yyyy-MM-dd');
    final departureStr = df.format(_selectedDepartureDate!);
    final arrivalStr = df.format(_calculatedArrivalDate!);

    final resolvedVehicleName = widget.package.isFamilyTour
        ? _selectedCarName
        : activeTripDate?.vehicleName;

    final bookingDraft = BookingModel(
      id: 0,
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      packageId: widget.package.id,
      packageName: widget.package.name,
      price: widget.package.price,
      quantity: _touristCount,
      carPrice: widget.package.isFamilyTour ? _selectedCarPrice : 0,
      totalPrice: _calculatedTotalPrice,
      departureDate: departureStr,
      arrivalDate: arrivalStr,
      bookingDate: DateTime.now().toString().substring(0, 19),
      message: _commentController.text.trim(),
      status: 0,
      vehicleId: widget.package.isFamilyTour ? null : activeTripDate?.vehicleId,
      vehicleName: resolvedVehicleName,
      tripDateId: requiresSeatSelection ? activeTripDate.id : null,
      selectedSeats: requiresSeatSelection
          ? List<String>.from(_selectedSeats)
          : const [],
      hotelId: _selectedHotel?.id,
      hotelName: _selectedHotel?.name,
      hotelRoomType: _selectedHotel?.roomType,
      hotelExtraPricePerPerson: _selectedHotel?.extraPrice ?? 0,
      hotelPrice: _hotelTotalPrice,
    );

    setState(() => _isSubmitting = false);

    final homeConfig =
        ref.read(homeConfigProvider).valueOrNull ?? HomeConfigModel.defaults();
    final advanceRule = AdvancePaymentRule.resolve(
      package: widget.package,
      config: homeConfig,
      totalPrice: bookingDraft.totalPrice,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingReviewScreen(
          booking: bookingDraft,
          vehicleName: resolvedVehicleName,
          advanceRule: advanceRule,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = ref.watch(authNotifierProvider);

    if (!isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('booking.title'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: context.tintBg(Colors.amber),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_outline,
                    size: 56,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  context.tr('booking.login_required_title'),
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('booking.login_required_msg', {
                    'name': widget.package.name,
                  }),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.textMuted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                    icon: const Icon(Icons.login),
                    label: Text(context.tr('booking.login_btn')),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final pkg = widget.package;

    // Live scheduled trip dates & active Express departure stream
    final liveDates = !pkg.isFamilyTour
        ? (ref.watch(tripDatesByPackageProvider(pkg.id)).valueOrNull ??
              _scheduledDates)
        : const <TripDateModel>[];

    TripDateModel? activeTripDate;
    if (!pkg.isFamilyTour && liveDates.isNotEmpty) {
      activeTripDate = liveDates.firstWhere(
        (d) => d.id == _selectedTripDateId,
        orElse: () => liveDates.first,
      );
      final streamedSingle = ref
          .watch(tripDateStreamProvider(activeTripDate.id))
          .valueOrNull;
      if (streamedSingle != null) {
        activeTripDate = streamedSingle;
      }
    }

    final effectiveMaxTourists = _effectiveMaxTouristsFor(activeTripDate);
    final showExpressSeats =
        !pkg.isFamilyTour &&
        activeTripDate != null &&
        activeTripDate.hasExpressSeatMap;

    // Filter out any seat that became occupied live while viewing
    final liveSelectedSeats = showExpressSeats
        ? _selectedSeats
              .where((s) => activeTripDate!.isSeatAvailable(s))
              .toList()
        : const <String>[];

    // Step numbering stays clean and sequential regardless of optional sections
    int sectionNo = 1;
    final scheduleSectionNo = sectionNo++;
    final touristsSectionNo = sectionNo++;
    final seatSectionNo = showExpressSeats ? sectionNo++ : 0;
    final hotelSectionNo = _availableHotels.isNotEmpty ? sectionNo++ : 0;
    final contactSectionNo = sectionNo++;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('booking.title'))),
      body: _isLoadingOptions
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Package Summary Card
                        Card(
                          color: context.tintBg(Colors.blue),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.luggage,
                                  size: 36,
                                  color: AppTheme.primary,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        pkg.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        context.tr('booking.package_summary', {
                                          'days': '${pkg.noOfDays}',
                                          'price': Formatters.formatCurrency(
                                            pkg.price,
                                          ),
                                        }),
                                        style: TextStyle(
                                          color: context.textMuted,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Section 1: Schedule & Transport
                        Text(
                          context.tr('booking.section_schedule', {
                            'n': '$scheduleSectionNo',
                          }),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),

                        if (pkg.isFamilyTour) ...[
                          Material(
                            color: context.surfaceColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: context.borderColor),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              leading: const Icon(
                                Icons.calendar_today,
                                color: AppTheme.primary,
                              ),
                              title: Text(
                                context.tr('booking.select_departure_date'),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _selectedDepartureDate != null
                                        ? Formatters.formatDate(
                                            _selectedDepartureDate,
                                          )
                                        : context.tr('booking.tap_choose_date'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    context.tr('booking.earliest_available', {
                                      'days':
                                          '${BookingScreen.familyTourMinLeadDays}',
                                    }),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: context.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward_ios,
                                size: 16,
                              ),
                              onTap: () async {
                                final firstDate =
                                    BookingScreen.earliestFamilyDepartureDate();
                                final lastDate = firstDate.add(
                                  const Duration(days: 365),
                                );
                                final initialDate =
                                    (_selectedDepartureDate != null &&
                                        !_selectedDepartureDate!.isBefore(
                                          firstDate,
                                        ))
                                    ? _selectedDepartureDate!
                                    : firstDate;
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: initialDate,
                                  firstDate: firstDate,
                                  lastDate: lastDate,
                                );
                                if (picked != null) {
                                  setState(
                                    () => _selectedDepartureDate = picked,
                                  );
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 16),

                          Text(
                            context.tr('booking.choose_vehicle'),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_carPrices != null) ...[
                            _buildCarOption(
                              vehicleIndex: 0,
                              name: 'Probox / Sedan',
                              maxCapacity: BookingScreen.proboxMaxTourists,
                              price: _carPrices!.car1Price,
                              icon: Icons.directions_car,
                            ),
                            const SizedBox(height: 8),
                            _buildCarOption(
                              vehicleIndex: 1,
                              name: 'Toyota HiAce / Combi',
                              maxCapacity: BookingScreen.hiaceMaxTourists,
                              price: _carPrices!.car2Price,
                              icon: Icons.airport_shuttle,
                            ),
                            const SizedBox(height: 8),
                            _buildCarOption(
                              vehicleIndex: 2,
                              name: 'Mini Express Coach',
                              maxCapacity: BookingScreen.coachMaxTourists,
                              price: _carPrices!.car3Price,
                              icon: Icons.directions_bus,
                            ),
                          ],
                        ] else ...[
                          // Scheduled Tour Departure Date Dropdown (with Express Seat Availability!)
                          DropdownButtonFormField<int>(
                            initialValue:
                                liveDates.any((d) => d.id == activeTripDate?.id)
                                ? activeTripDate?.id
                                : null,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: context.tr(
                                'booking.available_departure_date',
                              ),
                              prefixIcon: const Icon(
                                Icons.event_available,
                                color: AppTheme.primary,
                              ),
                            ),
                            items: liveDates.map((d) {
                              final dateLabel = Formatters.formatDateString(
                                d.departureDate,
                              );
                              final seatInfo = d.hasExpressSeatMap
                                  ? (d.availableSeatCount > 0
                                        ? context.tr('booking.seats_left', {
                                            'avail': '${d.availableSeatCount}',
                                            'total': '${d.totalBookableSeats}',
                                          })
                                        : context.tr('booking.sold_out_suffix'))
                                  : '';
                              return DropdownMenuItem<int>(
                                value: d.id,
                                child: Text(
                                  '$dateLabel$seatInfo',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val == null) return;
                              final pickedDate = liveDates.firstWhere(
                                (d) => d.id == val,
                              );
                              setState(() {
                                _selectedTripDateId = pickedDate.id;
                                _selectedDepartureDate = DateTime.tryParse(
                                  pickedDate.departureDate,
                                );
                                _selectedSeats.clear();
                                final newMax = _effectiveMaxTouristsFor(
                                  pickedDate,
                                );
                                if (newMax > 0 && _touristCount > newMax) {
                                  _touristCount = newMax;
                                }
                              });
                            },
                            validator: (val) => val == null
                                ? context.tr('booking.validate_departure_date')
                                : null,
                          ),
                        ],

                        const SizedBox(height: 12),
                        if (_calculatedArrivalDate != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: context.tintBg(Colors.green),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: context.tintBorder(Colors.green),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  size: 18,
                                  color: Color(0xFF028A66),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    context.tr('booking.return_date', {
                                      'date': Formatters.formatDate(
                                        _calculatedArrivalDate,
                                      ),
                                    }),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF028A66),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 24),

                        // Section 2: Number of Tourists
                        Text(
                          context.tr('booking.section_tourists', {
                            'n': '$touristsSectionNo',
                          }),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: context.surfaceColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: context.borderColor),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.tr('booking.number_of_tourists'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      effectiveMaxTourists <= 0
                                          ? context.tr(
                                              'booking.no_seats_left_date',
                                            )
                                          : (pkg.isFamilyTour &&
                                                    _carPrices != null
                                                ? context.tr(
                                                    'booking.persons_range',
                                                    {
                                                      'max':
                                                          '$effectiveMaxTourists',
                                                      'vehicle':
                                                          _selectedCarName,
                                                    },
                                                  )
                                                : context.tr(
                                                    'booking.max_persons',
                                                    {
                                                      'max':
                                                          '$effectiveMaxTourists',
                                                    },
                                                  )),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: effectiveMaxTourists <= 0
                                            ? Colors.red
                                            : context.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                    tooltip: context.tr(
                                      'booking.decrease_tourists',
                                    ),
                                    onPressed: _touristCount > 1
                                        ? () {
                                            setState(() {
                                              _touristCount--;
                                              while (_selectedSeats.length >
                                                  _touristCount) {
                                                _selectedSeats.removeLast();
                                              }
                                            });
                                          }
                                        : null,
                                  ),
                                  Text(
                                    '$_touristCount',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.add_circle_outline,
                                      color:
                                          _touristCount < effectiveMaxTourists
                                          ? AppTheme.primary
                                          : context.textFaint,
                                    ),
                                    tooltip:
                                        _touristCount < effectiveMaxTourists
                                        ? context.tr(
                                            'booking.increase_tourists',
                                          )
                                        : context.tr(
                                            'booking.max_tourists_allowed',
                                            {'max': '$effectiveMaxTourists'},
                                          ),
                                    onPressed:
                                        _touristCount < effectiveMaxTourists
                                        ? () => setState(() => _touristCount++)
                                        : null,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Section 3 (Optional): Interactive Express Coach Seat Selection
                        if (showExpressSeats) ...[
                          const SizedBox(height: 24),
                          Text(
                            context.tr('booking.section_seats', {
                              'n': '$seatSectionNo',
                            }),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.tr('booking.seat_instruction', {
                              'count': '$_touristCount',
                              'vehicle':
                                  activeTripDate.vehicleName ??
                                  context.tr('booking.express_coach'),
                            }),
                            style: TextStyle(
                              fontSize: 12,
                              color: context.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ExpressSeatMap(
                            seatLayout: activeTripDate.seatLayout ?? '2+1',
                            seatRows: activeTripDate.seatRows ?? 0,
                            hasBackRowBench: activeTripDate.hasBackRowBench,
                            bookedSeats: activeTripDate.bookedSeats,
                            blockedSeats: activeTripDate.blockedSeats,
                            selectedSeats: liveSelectedSeats,
                            maxSelectable: _touristCount,
                            vehicleTitle: activeTripDate.vehicleName,
                            onToggleSeat: (seatCode) =>
                                _toggleExpressSeat(seatCode, activeTripDate!),
                          ),
                        ],

                        // Section 4 (Optional): Partner Hotel Choice
                        if (_availableHotels.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Text(
                            context.tr('booking.section_hotel', {
                              'n': '$hotelSectionNo',
                            }),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.tr('booking.hotel_intro'),
                            style: TextStyle(
                              fontSize: 12,
                              color: context.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ..._availableHotels.map(
                            (hotel) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildHotelOptionCard(hotel),
                            ),
                          ),
                        ],

                        const SizedBox(height: 24),

                        // Contact Details
                        Text(
                          context.tr('booking.section_contact', {
                            'n': '$contactSectionNo',
                          }),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            labelText: context.tr('booking.full_name'),
                            prefixIcon: const Icon(Icons.person),
                          ),
                          validator: (val) => val == null || val.isEmpty
                              ? context.tr('booking.name_required')
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: context.tr('booking.phone_number'),
                            prefixIcon: const Icon(Icons.phone),
                          ),
                          validator: (val) => val == null || val.isEmpty
                              ? context.tr('booking.phone_required')
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: context.tr('booking.email_address'),
                            prefixIcon: const Icon(Icons.email),
                          ),
                          validator: (val) => val == null || val.isEmpty
                              ? context.tr('booking.email_required')
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _commentController,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: context.tr('booking.comments_optional'),
                            prefixIcon: const Icon(Icons.comment),
                          ),
                        ),

                        const SizedBox(height: 28),

                        // Price Breakdown
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: context.surfaceColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: context.borderColor),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(10),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      context.tr('booking.price_x_tourists', {
                                        'price': Formatters.formatCurrency(
                                          pkg.price,
                                        ),
                                        'count': '$_touristCount',
                                      }),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    Formatters.formatCurrency(
                                      pkg.price * _touristCount,
                                    ),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              if (pkg.isFamilyTour) ...[
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        context.tr('booking.vehicle_row', {
                                          'name': _selectedCarName,
                                        }),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      Formatters.formatCurrency(
                                        _selectedCarPrice,
                                      ),
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              if (showExpressSeats) ...[
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        context
                                            .tr('booking.express_seats_row', {
                                              'vehicle':
                                                  activeTripDate.vehicleName ??
                                                  context.tr('booking.coach'),
                                            }),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      liveSelectedSeats.isEmpty
                                          ? context.tr('booking.not_selected')
                                          : liveSelectedSeats.join(', '),
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color:
                                            liveSelectedSeats.length ==
                                                _touristCount
                                            ? AppTheme.primary
                                            : Colors.orange.shade800,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              if (_selectedHotel != null) ...[
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        context.tr('booking.hotel_row', {
                                          'name': _selectedHotel!.name,
                                        }),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      _hotelTotalPrice == 0
                                          ? context.tr('booking.included')
                                          : '+${Formatters.formatCurrency(_hotelTotalPrice)}',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: _hotelTotalPrice == 0
                                            ? const Color(0xFF028A66)
                                            : context.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              const Divider(height: 20),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    context.tr('booking.total_amount'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        Formatters.formatCurrency(
                                          _calculatedTotalPrice,
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 20,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Submit Button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => _submitBooking(activeTripDate),
                            child: _isSubmitting
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : Text(
                                    context.tr('booking.review_payment'),
                                    style: const TextStyle(fontSize: 16),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildHotelOptionCard(HotelModel hotel) {
    final isSelected = _selectedHotel?.id == hotel.id;
    final imageUrl = hotel.pictureUrl;
    final upgradePerPerson = hotel.extraPrice;

    return Material(
      color: isSelected ? AppTheme.primary.withAlpha(14) : context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSelected ? AppTheme.primary : context.borderColor,
          width: isSelected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() => _selectedHotel = hotel),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 74,
                  height: 74,
                  color: context.subtleFill,
                  child: imageUrl != null && imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.hotel_rounded,
                            color: AppTheme.primary,
                            size: 28,
                          ),
                        )
                      : const Icon(
                          Icons.hotel_rounded,
                          color: AppTheme.primary,
                          size: 28,
                        ),
                ),
              ),
              const SizedBox(width: 12),

              // Hotel Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            hotel.name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: context.textPrimary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (isSelected)
                          const Icon(
                            Icons.check_circle,
                            color: AppTheme.primary,
                            size: 20,
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        ...List.generate(
                          hotel.starRating,
                          (_) => const Icon(
                            Icons.star_rounded,
                            size: 13,
                            color: Colors.amber,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            hotel.location,
                            style: TextStyle(
                              fontSize: 11,
                              color: context.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hotel.roomType,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: hotel.isIncluded
                                ? context.tintBg(Colors.green)
                                : AppTheme.primary.withAlpha(20),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            hotel.isIncluded
                                ? context.tr('booking.included_zero')
                                : context.tr('booking.per_person_fee', {
                                    'price': Formatters.formatCurrency(
                                      upgradePerPerson,
                                    ),
                                  }),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: hotel.isIncluded
                                  ? const Color(0xFF028A66)
                                  : AppTheme.primary,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => _showHotelDetailsSheet(hotel),
                          child: Text(
                            context.tr('booking.view_details'),
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHotelDetailsSheet(HotelModel hotel) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.borderColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (hotel.allPictures.isNotEmpty) ...[
                SizedBox(
                  height: 180,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: hotel.allPictures.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, idx) => ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        hotel.allPictures[idx],
                        width: 280,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Text(
                hotel.name,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  ...List.generate(
                    hotel.starRating,
                    (_) => const Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: Colors.amber,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      hotel.location,
                      style: TextStyle(color: context.textMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('booking.room_type', {'type': hotel.roomType}),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                hotel.isIncluded
                    ? context.tr('booking.hotel_included_detail')
                    : context.tr('booking.hotel_upgrade_fee', {
                        'price': Formatters.formatCurrency(hotel.extraPrice),
                      }),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: hotel.isIncluded
                      ? const Color(0xFF028A66)
                      : AppTheme.primary,
                ),
              ),
              if (hotel.amenities.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: hotel.amenities
                      .map(
                        (a) => Chip(
                          label: Text(a, style: const TextStyle(fontSize: 11)),
                          visualDensity: VisualDensity.compact,
                        ),
                      )
                      .toList(),
                ),
              ],
              if (hotel.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  hotel.description,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.textPrimary,
                    height: 1.5,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() => _selectedHotel = hotel);
                    Navigator.pop(ctx);
                  },
                  child: Text(context.tr('booking.select_this_hotel')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCarOption({
    required int vehicleIndex,
    required String name,
    required int maxCapacity,
    required int price,
    required IconData icon,
  }) {
    final isSelected = _selectedVehicleIndex == vehicleIndex;

    return Material(
      color: isSelected ? AppTheme.primary.withAlpha(20) : context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? AppTheme.primary : context.borderColor,
          width: isSelected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          final wasAdjusted = _touristCount > maxCapacity;
          setState(() {
            _selectedVehicleIndex = vehicleIndex;
            _selectedCarPrice = price;
            _selectedCarName = name;
            if (_touristCount > maxCapacity) {
              _touristCount = maxCapacity;
            }
          });
          if (wasAdjusted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  context.tr('booking.count_adjusted', {
                    'max': '$maxCapacity',
                    'name': name,
                  }),
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(
                icon,
                color: isSelected ? AppTheme.primary : context.textMuted,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      context.tr('booking.max_capacity', {'n': '$maxCapacity'}),
                      style: TextStyle(fontSize: 12, color: context.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  Formatters.formatCurrency(price),
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isSelected ? AppTheme.primary : context.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
