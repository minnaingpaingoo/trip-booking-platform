import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:signature/signature.dart';
import '../../../data/models/booking_model.dart';
import '../../../state/providers.dart';
import 'voucher_screen.dart';

class SignatureScreen extends ConsumerStatefulWidget {
  final BookingModel booking;

  const SignatureScreen({super.key, required this.booking});

  @override
  ConsumerState<SignatureScreen> createState() => _SignatureScreenState();
}

class _SignatureScreenState extends ConsumerState<SignatureScreen> {
  late final SignatureController _sigController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _sigController = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );
  }

  @override
  void dispose() {
    _sigController.dispose();
    super.dispose();
  }

  Future<void> _saveSignature() async {
    if (_sigController.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign inside the box to confirm.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final pngBytes = await _sigController.toPngBytes();
      if (pngBytes != null) {
        await ref
            .read(bookingRepositoryProvider)
            .uploadSignature(widget.booking.id, pngBytes);
      }

      if (mounted) {
        // Refresh bookings provider so it shows up in history immediately
        ref.read(myBookingsProvider.notifier).loadBookings();

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => VoucherScreen(booking: widget.booking),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving signature: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Digital Signature'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sign to Confirm Booking #${widget.booking.id}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              'Tourist: ${widget.booking.name} • ${widget.booking.packageName}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 20),

            // Canvas Container
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400, width: 1.5),
                  color: Colors.grey.shade50,
                ),
                child: Column(
                  children: [
                    Signature(
                      controller: _sigController,
                      height: 260,
                      backgroundColor: Colors.white,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      color: Colors.grey.shade100,
                      child: Row(
                        children: [
                          const Icon(Icons.gesture, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(
                            'Sign with finger or stylus above',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => _sigController.clear(),
                            icon: const Icon(Icons.clear, size: 16, color: Colors.red),
                            label: const Text('Clear', style: TextStyle(color: Colors.red, fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Confirmation Notice
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.verified_user, color: Colors.orange, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'By signing, you agree to our travel agency terms & conditions and confirm the reservation.',
                      style: TextStyle(fontSize: 12, color: Colors.brown.shade800),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveSignature,
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Confirm & Generate Voucher', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
