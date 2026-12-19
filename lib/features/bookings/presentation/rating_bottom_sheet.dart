import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:plan_karo_app/core/repositories/review_repository.dart';
import 'package:plan_karo_app/core/repositories/booking_repository.dart';
import 'package:plan_karo_app/core/models/models.dart';

class RatingBottomSheet extends ConsumerStatefulWidget {
  final Booking booking;
  const RatingBottomSheet({super.key, required this.booking});

  @override
  ConsumerState<RatingBottomSheet> createState() => _RatingBottomSheetState();
}

class _RatingBottomSheetState extends ConsumerState<RatingBottomSheet> {
  double _rating = 5.0;
  final List<String> _selectedTags = [];
  final _commentController = TextEditingController();
  bool _isLoading = false;

  final List<String> _availableTags = [
    'Cleanliness',
    'Delicious Food',
    'Great Service',
    'Beautiful Decor',
    'Value for Money',
    'Professional Staff',
    'Ample Parking',
  ];

  Future<void> _submit() async {
    setState(() => _isLoading = true);

    try {
      final repository = ref.read(reviewRepositoryProvider);
      
      await repository.submitReview(
        bookingId: widget.booking.id,
        venueId: widget.booking.hall?.venueId ?? '',
        hallId: widget.booking.hallId,
        rating: _rating.toInt(),
        tags: _selectedTags,
        comment: _commentController.text.isEmpty ? null : _commentController.text,
      );

      if (mounted) {
        // Invalidate both bookings and any review-specific providers
        ref.invalidate(myBookingsProvider);
        ref.invalidate(bookingReviewProvider(widget.booking.id));
        
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thank you for your feedback!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF064E3B);
    const goldColor = Color(0xFFCA8A04);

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
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Rate Experience',
              style: GoogleFonts.bodoniModa(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'How was your time at ${widget.booking.hall?.venue?.name ?? "the venue"}?',
              textAlign: TextAlign.center,
              style: GoogleFonts.jost(color: Colors.grey[600]),
            ),
            const SizedBox(height: 32),
            
            // Star Rating
            RatingBar.builder(
              initialRating: 5,
              minRating: 1,
              direction: Axis.horizontal,
              allowHalfRating: false,
              itemCount: 5,
              itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
              itemBuilder: (context, _) => const Icon(
                Icons.star_rounded,
                color: goldColor,
              ),
              onRatingUpdate: (rating) {
                setState(() => _rating = rating);
              },
            ),
            
            const SizedBox(height: 32),
            
            // Tags Section
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'What stood out?',
                style: GoogleFonts.jost(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _availableTags.map((tag) {
                final isSelected = _selectedTags.contains(tag);
                return FilterChip(
                  label: Text(tag),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedTags.add(tag);
                      } else {
                        _selectedTags.remove(tag);
                      }
                    });
                  },
                  selectedColor: primaryColor.withValues(alpha: 0.1),
                  checkmarkColor: primaryColor,
                  labelStyle: GoogleFonts.jost(
                    color: isSelected ? primaryColor : Colors.grey[700],
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                  backgroundColor: Colors.grey[50],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isSelected ? primaryColor : Colors.transparent,
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 32),
            
            // Comment Input
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Additional comments (Optional)',
                style: GoogleFonts.jost(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _commentController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Share more details about your experience...',
                hintStyle: GoogleFonts.jost(fontSize: 14),
                filled: true,
                fillColor: Colors.grey[50],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 32),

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
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : Text(
                        'Submit Feedback',
                        style: GoogleFonts.jost(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
