import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:plan_karo_app/core/repositories/booking_repository.dart';
import 'package:plan_karo_app/core/models/models.dart';

class PaymentUploadBottomSheet extends ConsumerStatefulWidget {
  final Booking booking;
  const PaymentUploadBottomSheet({super.key, required this.booking});

  @override
  ConsumerState<PaymentUploadBottomSheet> createState() =>
      _PaymentUploadBottomSheetState();
}

class _PaymentUploadBottomSheetState
    extends ConsumerState<PaymentUploadBottomSheet> {
  final _tidController = TextEditingController();
  final _noteController = TextEditingController();
  late final TextEditingController _amountController;
  XFile? _receiptImage;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: _suggestedAmount.toString(),
    );
  }

  @override
  void dispose() {
    _tidController.dispose();
    _noteController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  int get _suggestedAmount => widget.booking.remainingAmount > 0
      ? widget.booking.remainingAmount
      : widget.booking.primaryDueAmount;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (image != null) {
      setState(() {
        _receiptImage = image;
        _errorMessage = null;
      });
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final transactionId = _tidController.text.trim();
    final note = _noteController.text.trim();

    if (transactionId.isEmpty || _receiptImage == null) {
      setState(() {
        _errorMessage = 'Please provide Transaction ID and Receipt Image.';
      });
      return;
    }

    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() {
        _errorMessage = 'Please enter a valid payment amount.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repository = ref.read(bookingRepositoryProvider);

      // 1. Upload image to Supabase
      final bytes = await _receiptImage!.readAsBytes();
      final pathParts = _receiptImage!.path.split('.');
      final extension = pathParts.length > 1 ? pathParts.last : 'jpg';
      final fileName =
          'receipt_${DateTime.now().millisecondsSinceEpoch}.$extension';

      final receipt = await repository.uploadPaymentReceipt(
        bookingId: widget.booking.id,
        bytes: bytes,
        fileName: fileName,
      );

      // 2. Submit payment record
      await repository.submitPaymentProof(
        bookingId: widget.booking.id,
        amount: amount,
        transactionId: transactionId,
        note: note.isEmpty ? null : note,
        receiptUrl: receipt.url,
        receiptPath: receipt.path,
      );

      if (mounted) {
        ref.invalidate(myBookingsProvider);
        ref.invalidate(myBookingProvider(widget.booking.id));
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment proof submitted successfully!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = _friendlyError(e));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _friendlyError(Object error) {
    final message = error.toString().replaceFirst('Exception: ', '').trim();
    if (message.toLowerCase().contains('row-level security')) {
      return 'Upload failed because this booking is not linked to your customer account. Please refresh reservations and try again.';
    }
    if (message.toLowerCase().contains('bucket')) {
      return 'Receipt storage is not ready. Please ask the admin to run the latest Supabase schema.';
    }
    if (message.isEmpty) {
      return 'Payment proof could not be submitted. Please try again.';
    }
    return message;
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF064E3B);

    return Container(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 32,
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Secure Payment Proof',
              style: GoogleFonts.bodoniModa(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please upload your transaction details for verification.',
              style: GoogleFonts.jost(color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            Text(
              'Suggested amount due: PKR $_suggestedAmount',
              style: GoogleFonts.jost(
                color: primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 32),

            Text(
              'Amount',
              style: GoogleFonts.jost(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'Enter the amount you paid',
                filled: true,
                fillColor: Colors.grey[50],
                prefixText: 'PKR ',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 20),

            Text(
              'Transaction ID (TID)',
              style: GoogleFonts.jost(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _tidController,
              decoration: InputDecoration(
                hintText: 'Enter TID from your receipt',
                filled: true,
                fillColor: Colors.grey[50],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Note Input
            Text(
              'Payment Note (Optional)',
              style: GoogleFonts.jost(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              decoration: InputDecoration(
                hintText: 'e.g., Paid via JazzCash',
                filled: true,
                fillColor: Colors.grey[50],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Image Picker
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: double.infinity,
                height: 160,
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.02),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: primaryColor.withValues(alpha: 0.1),
                    width: 2,
                    style: _receiptImage == null
                        ? BorderStyle.solid
                        : BorderStyle.none,
                  ),
                ),
                child: _receiptImage != null
                    ? Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Image.file(
                              File(_receiptImage!.path),
                              width: double.infinity,
                              height: 160,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            right: 12,
                            top: 12,
                            child: CircleAvatar(
                              backgroundColor: Colors.black54,
                              child: IconButton(
                                icon: const Icon(
                                  Icons.refresh,
                                  color: Colors.white,
                                ),
                                onPressed: _pickImage,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.add_a_photo_rounded,
                            size: 40,
                            color: primaryColor,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Tap to upload screenshot',
                            style: GoogleFonts.jost(
                              color: primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 48),

            if (_errorMessage != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
                ),
                child: Text(
                  _errorMessage!,
                  style: GoogleFonts.jost(
                    color: Colors.red[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Submit Button
            SizedBox(
              width: double.infinity,
              child: PlatformElevatedButton(
                onPressed: _isLoading ? null : _submit,
                material: (_, _) => MaterialElevatedButtonData(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                child: _isLoading
                    ? const PlatformCircularProgressIndicator()
                    : Text(
                        'Submit Verification Request',
                        style: GoogleFonts.jost(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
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
