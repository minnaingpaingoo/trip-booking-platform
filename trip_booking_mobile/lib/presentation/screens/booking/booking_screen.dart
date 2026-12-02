import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../data/models/package_model.dart';
import '../../../data/models/car_price_model.dart';
import '../../../data/models/trip_date_model.dart';
import '../../../data/models/booking_model.dart';
import '../../../state/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import 'booking_review_screen.dart';
import '../auth/login_screen.dart';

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
  int _touristCount = 1;
  int _selectedVehicleIndex = 0;
  int _selectedCarPrice = 0;
  String _selectedCarName = 'Probox / Sedan';

  CarPriceModel? _carPrices;
  List<TripDateModel> _scheduledDates = [];
  bool _isLoadingOptions = true;
  bool _isSubmitting = false;

  int get _effectiveMaxTourists {
    if (!widget.package.isFamilyTour || _carPrices == null) {
      return BookingScreen.maxTourists;
    }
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

    if (widget.package.isFamilyTour) {
      _carPrices = await pkgRepo.getCarPrice(widget.package.id);
      if (_carPrices != null) {
        _selectedVehicleIndex = 0;
        _selectedCarPrice = _carPrices!.car1Price;
        _selectedCarName = 'Probox / Sedan';
        if (_touristCount > _effectiveMaxTourists) {
          _touristCount = _effectiveMaxTourists;
        }
      }
      // Family tours require at least 3 days advance notice (Today + 3 days)
      _selectedDepartureDate = BookingScreen.earliestFamilyDepartureDate();
    } else {
      _scheduledDates = await pkgRepo.getTripDates(widget.package.id);
      if (_scheduledDates.isNotEmpty) {
        _selectedDepartureDate = DateTime.tryParse(
          _scheduledDates.first.departureDate,
        );
      }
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

  int get _calculatedTotalPrice {
    final basePrice = widget.package.price * _touristCount;
    if (widget.package.isFamilyTour) {
      return _selectedCarPrice + basePrice;
    }
    return basePrice;
  }

  DateTime? get _calculatedArrivalDate {
    if (_selectedDepartureDate == null) return null;
    return _selectedDepartureDate!.add(
      Duration(days: widget.package.noOfDays - 1),
    );
  }

  Future<void> _submitBooking() async {
    if (!_formKey.currentState!.validate()) return;
    if (_touristCount < 1 || _touristCount > _effectiveMaxTourists) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.package.isFamilyTour && _carPrices != null
                ? 'Number of tourists must be between 1 and $_effectiveMaxTourists for $_selectedCarName.'
                : 'Number of tourists must be between 1 and $_effectiveMaxTourists.',
          ),
        ),
      );
      return;
    }
    if (_selectedDepartureDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a departure date.')),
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
              'Family tour departure date must be on or after ${Formatters.formatDate(minDate)}.',
            ),
          ),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);

    final df = DateFormat('yyyy-MM-dd');
    final departureStr = df.format(_selectedDepartureDate!);
    final arrivalStr = df.format(_calculatedArrivalDate!);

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
      status: 0, // Pending confirmation until reviewed and submitted
    );

    setState(() => _isSubmitting = false);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingReviewScreen(
          booking: bookingDraft,
          vehicleName: widget.package.isFamilyTour ? _selectedCarName : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = ref.watch(authNotifierProvider);

    if (!isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('Book Tour Package')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_outline,
                    size: 56,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Login Required to Book',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Guest visitors cannot create reservations. Please log in or create an account to book "${widget.package.name}".',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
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
                    label: const Text('Log In to Continue'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final pkg = widget.package;

    return Scaffold(
      appBar: AppBar(title: const Text('Book Tour Package')),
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
                          color: Colors.blue.shade50,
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
                                        '${pkg.noOfDays} Days • ${Formatters.formatCurrency(pkg.price)} per person',
                                        style: TextStyle(
                                          color: Colors.grey.shade700,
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

                        // Section 1: Dates & Vehicle
                        Text(
                          '1. Schedule & Transport',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),

                        // Family Tour: Custom Date Picker (Today + 3 days minimum)
                        if (pkg.isFamilyTour) ...[
                          Material(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: Colors.grey.shade300),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              leading: const Icon(
                                Icons.calendar_today,
                                color: AppTheme.primary,
                              ),
                              title: const Text('Select Departure Date'),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _selectedDepartureDate != null
                                        ? Formatters.formatDate(
                                            _selectedDepartureDate,
                                          )
                                        : 'Tap to choose date',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Earliest available: Today + ${BookingScreen.familyTourMinLeadDays} days',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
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

                          // Vehicle Selection
                          const Text(
                            'Choose Vehicle for Family Tour:',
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
                          // Regular Tour: Dropdown of scheduled fixed dates
                          DropdownButtonFormField<String>(
                            initialValue: _selectedDepartureDate != null
                                ? DateFormat(
                                    'yyyy-MM-dd',
                                  ).format(_selectedDepartureDate!)
                                : null,
                            decoration: const InputDecoration(
                              labelText: 'Available Departure Date',
                              prefixIcon: Icon(
                                Icons.event_available,
                                color: AppTheme.primary,
                              ),
                            ),
                            items: _scheduledDates.map((d) {
                              return DropdownMenuItem<String>(
                                value: d.departureDate,
                                child: Text(
                                  Formatters.formatDateString(d.departureDate),
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(
                                  () => _selectedDepartureDate =
                                      DateTime.tryParse(val),
                                );
                              }
                            },
                            validator: (val) => val == null
                                ? 'Please select a departure date'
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
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green.shade200),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  size: 18,
                                  color: Color(0xFF028A66),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Return Date: ${Formatters.formatDate(_calculatedArrivalDate)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF028A66),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 24),

                        // Section 2: Number of Tourists
                        Text(
                          '2. Tourists',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Number of Tourists:',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      pkg.isFamilyTour && _carPrices != null
                                          ? '1–$_effectiveMaxTourists persons ($_selectedCarName)'
                                          : 'Maximum $_effectiveMaxTourists persons per booking',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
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
                                    tooltip: 'Decrease tourists',
                                    onPressed: _touristCount > 1
                                        ? () => setState(() => _touristCount--)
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
                                          _touristCount < _effectiveMaxTourists
                                          ? AppTheme.primary
                                          : Colors.grey.shade400,
                                    ),
                                    tooltip:
                                        _touristCount < _effectiveMaxTourists
                                        ? 'Increase tourists'
                                        : 'Maximum $_effectiveMaxTourists tourists allowed',
                                    onPressed:
                                        _touristCount < _effectiveMaxTourists
                                        ? () => setState(() => _touristCount++)
                                        : null,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Section 3: Contact Details
                        Text(
                          '3. Tourist Information',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            prefixIcon: Icon(Icons.person),
                          ),
                          validator: (val) => val == null || val.isEmpty
                              ? 'Please enter your name'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone Number',
                            prefixIcon: Icon(Icons.phone),
                          ),
                          validator: (val) => val == null || val.isEmpty
                              ? 'Please enter your phone number'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email Address',
                            prefixIcon: Icon(Icons.email),
                          ),
                          validator: (val) => val == null || val.isEmpty
                              ? 'Please enter your email'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _commentController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Special Requests / Comments (Optional)',
                            prefixIcon: Icon(Icons.comment),
                          ),
                        ),

                        const SizedBox(height: 28),

                        // Price Breakdown
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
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
                                      '${Formatters.formatCurrency(pkg.price)} × $_touristCount Tourist(s)',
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
                                        'Vehicle: $_selectedCarName',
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
                              const Divider(height: 20),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Total Amount',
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
                            onPressed: _isSubmitting ? null : _submitBooking,
                            child: _isSubmitting
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : const Text(
                                    'Review & Payment',
                                    style: TextStyle(fontSize: 16),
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

  Widget _buildCarOption({
    required int vehicleIndex,
    required String name,
    required int maxCapacity,
    required int price,
    required IconData icon,
  }) {
    final isSelected = _selectedVehicleIndex == vehicleIndex;

    return InkWell(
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
        if (wasAdjusted && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Tourist count adjusted to $maxCapacity (max for $name).',
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primary : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? AppTheme.primary : Colors.grey),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    '1–$maxCapacity Tourists',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  Formatters.formatCurrency(price),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isSelected ? AppTheme.primary : Colors.grey.shade800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
