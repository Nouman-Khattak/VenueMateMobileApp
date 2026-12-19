import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:plan_karo_app/core/models/models.dart';
import 'package:plan_karo_app/core/providers/theme_provider.dart';
import 'package:plan_karo_app/core/repositories/booking_repository.dart';
import 'package:plan_karo_app/core/theme/app_theme.dart';
import 'package:plan_karo_app/features/bookings/presentation/payment_upload_bottom_sheet.dart';
import 'package:plan_karo_app/features/bookings/presentation/receipt_viewer_screen.dart';

class BookingDetailScreen extends ConsumerWidget {
  const BookingDetailScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingAsync = ref.watch(myBookingProvider(bookingId));
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    return PlatformScaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: PlatformAppBar(
        title: Text(
          'Reservation Details',
          style: GoogleFonts.bodoniModa(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).appBarTheme.foregroundColor,
          ),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      ),
      body: bookingAsync.when(
        data: (booking) {
          if (booking == null) {
            return const Center(child: Text('Reservation not found.'));
          }

          return _BookingDetailBody(booking: booking, isDark: isDark);
        },
        loading: () => const Center(child: PlatformCircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Text(
            'Error: $error',
            style: TextStyle(color: isDark ? Colors.white : Colors.black),
          ),
        ),
      ),
    );
  }
}

class _BookingDetailBody extends ConsumerWidget {
  const _BookingDetailBody({required this.booking, required this.isDark});

  final Booking booking;
  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final dateLabel = DateFormat('MMMM d, yyyy').format(booking.date);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _SectionCard(
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                booking.hall?.venue?.name ?? 'Plan Karo Reservation',
                style: GoogleFonts.bodoniModa(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : primaryColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                booking.hall?.name ?? 'Selected Hall',
                style: GoogleFonts.jost(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StatusPill(
                    label: booking.status.replaceAll('_', ' ').toUpperCase(),
                    isDark: isDark,
                    color: primaryColor,
                  ),
                  _StatusPill(
                    label: booking.paymentLifecycleStatus
                        .replaceAll('_', ' ')
                        .toUpperCase(),
                    isDark: isDark,
                    color: AppTheme.goldColor,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _DetailRow(label: 'Date', value: dateLabel, isDark: isDark),
              _DetailRow(
                label: 'Slot',
                value: booking.slot.toUpperCase(),
                isDark: isDark,
              ),
              _DetailRow(
                label: 'Guest Count',
                value: '${booking.guestCount ?? 0}',
                isDark: isDark,
              ),
              _DetailRow(
                label: 'Event Type',
                value: booking.eventType ?? 'General',
                isDark: isDark,
              ),
              _DetailRow(
                label: 'Booked For',
                value: booking.customerName ?? 'Guest',
                isDark: isDark,
              ),
              _DetailRow(
                label: 'Phone',
                value: booking.customerPhone ?? '-',
                isDark: isDark,
                isLast: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (booking.decorSelection != null) ...[
          _SectionCard(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Decor Selection',
                  style: GoogleFonts.jost(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 20),
                _DetailRow(
                  label: 'Package',
                  value: booking.decorSelection!.packageName,
                  isDark: isDark,
                ),
                _DetailRow(
                  label: 'Base',
                  value: 'PKR ${booking.decorSelection!.basePrice}',
                  isDark: isDark,
                ),
                _DetailRow(
                  label: 'Add-ons',
                  value: 'PKR ${booking.decorSelection!.addonsTotal}',
                  isDark: isDark,
                ),
                _DetailRow(
                  label: 'Custom',
                  value: 'PKR ${booking.decorSelection!.customizationTotal}',
                  isDark: isDark,
                ),
                _DetailRow(
                  label: 'Decor Total',
                  value: 'PKR ${booking.decorSelection!.finalDecorTotal}',
                  isDark: isDark,
                  isLast:
                      booking.decorSelection!.addons.isEmpty &&
                      booking.decorSelection!.customizations.isEmpty,
                ),
                if (booking.decorSelection!.addons.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    booking.decorSelection!.addons
                        .map((addon) => addon.addonName)
                        .join(', '),
                    style: TextStyle(
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (booking.decorSelection!.customizations.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ...booking.decorSelection!.customizations.map(
                    (customization) => _DetailRow(
                      label: customization.optionName,
                      value: customization.selectedValue,
                      isDark: isDark,
                      isLast:
                          customization ==
                          booking.decorSelection!.customizations.last,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        _SectionCard(
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Booking Timeline',
                style: GoogleFonts.jost(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 20),
              ..._buildTimeline(
                booking,
              ).map((step) => _TimelineTile(step: step, isDark: isDark)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (booking.canStartChat || booking.hasChat) ...[
          _SectionCard(
            isDark: isDark,
            child: Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.forum_outlined, color: primaryColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.hasChat
                            ? 'Conversation active'
                            : 'Chat with hall owner',
                        style: GoogleFonts.jost(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      Text(
                        'Coordinate event details from this reservation.',
                        style: TextStyle(
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => context.push('/bookings/${booking.id}/chat'),
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        _SectionCard(
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Payment Summary',
                style: GoogleFonts.jost(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 20),
              _DetailRow(
                label: 'Total Estimate',
                value: 'PKR ${booking.totalPrice}',
                isDark: isDark,
              ),
              _DetailRow(
                label: 'Deposit Due',
                value: 'PKR ${booking.primaryDueAmount}',
                isDark: isDark,
              ),
              _DetailRow(
                label: 'Submitted / Counted',
                value: 'PKR ${booking.nonRejectedPaidAmount}',
                isDark: isDark,
              ),
              _DetailRow(
                label: 'Pending Verification',
                value: 'PKR ${booking.pendingVerificationAmount}',
                isDark: isDark,
              ),
              _DetailRow(
                label: 'Outstanding',
                value: 'PKR ${booking.remainingAmount}',
                isDark: isDark,
                isLast: true,
              ),
              if (booking.remainingAmount > 0 &&
                  booking.status.trim().toLowerCase() == 'approved') ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: PlatformElevatedButton(
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) =>
                            PaymentUploadBottomSheet(booking: booking),
                      );
                    },
                    material: (context, platform) => MaterialElevatedButtonData(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                    child: const Text('Upload Payment Proof'),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionCard(
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Payment History',
                style: GoogleFonts.jost(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 16),
              if ((booking.payments ?? const <Payment>[]).isEmpty)
                Text(
                  'No payment submissions yet.',
                  style: TextStyle(
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                )
              else
                ...booking.payments!.map(
                  (payment) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.03)
                            : Colors.grey[50],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'PKR ${payment.amount}',
                                style: GoogleFonts.jost(
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                              _StatusPill(
                                label: payment.status
                                    .replaceAll('_', ' ')
                                    .toUpperCase(),
                                isDark: isDark,
                                color: AppTheme.goldColor,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Reference: ${payment.reference ?? '-'}',
                            style: TextStyle(
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                            ),
                          ),
                          Text(
                            DateFormat(
                              'MMM d, yyyy • h:mm a',
                            ).format(payment.createdAt),
                            style: TextStyle(
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                            ),
                          ),
                          if ((payment.receiptUrl ?? '').isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _ReceiptActionChip(
                              isDark: isDark,
                              onTap: () {
                                Navigator.of(context).push(
                                  platformPageRoute(
                                    context: context,
                                    builder: (_) => ReceiptViewerScreen(
                                      receiptUrl: payment.receiptUrl!,
                                      title: 'Payment Proof',
                                      subtitle:
                                          'Reference ${payment.reference ?? '-'}',
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  List<_TimelineStep> _buildTimeline(Booking booking) {
    final paymentStatus = booking.paymentLifecycleStatus.toLowerCase();

    return [
      const _TimelineStep(
        label: 'Request Submitted',
        description: 'Your booking request is in the queue.',
        isComplete: true,
      ),
      _TimelineStep(
        label: 'Owner Review',
        description: booking.status == 'pending'
            ? 'Waiting for venue review.'
            : 'Your booking has been reviewed.',
        isComplete: booking.status != 'pending',
      ),
      _TimelineStep(
        label: 'Approval',
        description: booking.status == 'approved'
            ? 'The venue approved your reservation.'
            : booking.status == 'rejected'
            ? 'The venue rejected this reservation.'
            : 'Awaiting decision.',
        isComplete:
            booking.status == 'approved' || booking.status == 'rejected',
        isFailed: booking.status == 'rejected',
      ),
      _TimelineStep(
        label: 'Payment Check',
        description: paymentStatus == 'pending_verification'
            ? 'Your payment proof is waiting for verification.'
            : paymentStatus == 'verified' || paymentStatus == 'paid'
            ? 'Payment has been verified.'
            : paymentStatus == 'rejected'
            ? 'A payment submission was rejected.'
            : 'Deposit is still due.',
        isComplete: paymentStatus == 'verified' || paymentStatus == 'paid',
        isFailed: paymentStatus == 'rejected',
      ),
      _TimelineStep(
        label: 'Event Complete',
        description: booking.status == 'completed'
            ? 'Your event is completed.'
            : 'This step completes after the event finishes.',
        isComplete: booking.status == 'completed',
      ),
    ];
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child, required this.isDark});

  final Widget child;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.grey[100]!,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.transparent
                : Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.isDark,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isDark;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: Colors.grey[500])),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.isDark,
    required this.color,
  });

  final String label;
  final bool isDark;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white : color,
        ),
      ),
    );
  }
}

class _TimelineStep {
  const _TimelineStep({
    required this.label,
    required this.description,
    required this.isComplete,
    this.isFailed = false,
  });

  final String label;
  final String description;
  final bool isComplete;
  final bool isFailed;
}

class _TimelineTile extends StatelessWidget {
  const _TimelineTile({required this.step, required this.isDark});

  final _TimelineStep step;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final indicatorColor = step.isFailed
        ? Colors.red
        : step.isComplete
        ? AppTheme.darkPrimaryColor
        : Colors.grey;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 4),
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: indicatorColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.label,
                  style: GoogleFonts.jost(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  step.description,
                  style: TextStyle(
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptActionChip extends StatelessWidget {
  const _ReceiptActionChip({required this.isDark, required this.onTap});

  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accentColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: isDark ? 0.18 : 0.08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.receipt_long_outlined, size: 18, color: accentColor),
              const SizedBox(width: 8),
              Text(
                'Uploaded Receipt',
                style: GoogleFonts.jost(
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
