import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:plan_karo_app/core/repositories/review_repository.dart';
import 'package:plan_karo_app/core/repositories/booking_repository.dart';
import 'package:plan_karo_app/core/models/models.dart';
import 'package:plan_karo_app/features/bookings/presentation/rating_bottom_sheet.dart';
import 'package:plan_karo_app/features/bookings/presentation/payment_upload_bottom_sheet.dart';

import 'package:plan_karo_app/core/theme/app_theme.dart';
import 'package:plan_karo_app/core/providers/theme_provider.dart';
import 'package:plan_karo_app/features/bookings/presentation/receipt_viewer_screen.dart';

class MyBookingsScreen extends ConsumerWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(myBookingsProvider);
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    return PlatformScaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: PlatformAppBar(
        title: Text(
          'My Reservations',
          style: GoogleFonts.bodoniModa(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).appBarTheme.foregroundColor,
          ),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      ),
      body: RefreshIndicator(
        color: isDark ? AppTheme.darkPrimaryColor : AppTheme.primaryColor,
        onRefresh: () => ref.refresh(myBookingsProvider.future),
        child: bookingsAsync.when(
          data: (bookings) => _buildBookingList(context, bookings, isDark),
          loading: () => _buildScrollableState(
            context,
            const PlatformCircularProgressIndicator(),
          ),
          error: (err, stack) => _buildScrollableState(
            context,
            Text(
              'Error: $err',
              style: TextStyle(color: isDark ? Colors.white : Colors.black),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBookingList(
    BuildContext context,
    List<Booking> bookings,
    bool isDark,
  ) {
    if (bookings.isEmpty) {
      return _buildScrollableState(
        context,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 64,
              color: isDark ? Colors.grey[800] : Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'No reservations yet',
              style: GoogleFonts.jost(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        final booking = bookings[index];
        return _BookingCard(booking: booking);
      },
    );
  }

  Widget _buildScrollableState(BuildContext context, Widget child) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.65,
          child: Center(child: child),
        ),
      ],
    );
  }
}

class _BookingCard extends ConsumerWidget {
  final Booking booking;
  const _BookingCard({required this.booking});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    final venueName = booking.hall?.venue?.name ?? 'Elite Venue';
    final dateStr = DateFormat('MMMM d, yyyy').format(booking.date);
    final primaryColor = isDark
        ? AppTheme.darkPrimaryColor
        : AppTheme.primaryColor;
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;
    final paymentStatus = booking.paymentLifecycleStatus;
    final receiptPayment = booking.latestPaymentWithReceipt;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.transparent
                : Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.grey[100]!,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 380;
              final statusBadges = Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StatusBadge(
                    status: booking.status,
                    type: BadgeType.booking,
                    isDark: isDark,
                  ),
                  _StatusBadge(
                    status: paymentStatus,
                    type: BadgeType.payment,
                    isDark: isDark,
                  ),
                ],
              );

              final priceSummary = Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'PKR ${booking.totalPrice}',
                      style: GoogleFonts.jost(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: primaryColor,
                      ),
                    ),
                  ),
                  Consumer(
                    builder: (context, ref, _) {
                      final reviewAsync = ref.watch(
                        bookingReviewProvider(booking.id),
                      );
                      final goldColor = isDark
                          ? AppTheme.darkGoldColor
                          : AppTheme.goldColor;
                      return reviewAsync.maybeWhen(
                        data: (review) => review != null
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.star_rounded,
                                    size: 14,
                                    color: goldColor,
                                  ),
                                  Text(
                                    ' ${review.rating}.0',
                                    style: GoogleFonts.jost(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: goldColor,
                                    ),
                                  ),
                                ],
                              )
                            : const SizedBox.shrink(),
                        orElse: () => const SizedBox.shrink(),
                      );
                    },
                  ),
                ],
              );

              if (isCompact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    statusBadges,
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: priceSummary,
                    ),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: statusBadges),
                  const SizedBox(width: 12),
                  Flexible(child: priceSummary),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          Text(
            venueName,
            style: GoogleFonts.bodoniModa(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.grey[800],
            ),
          ),
          Text(
            booking.hall?.name ?? 'Main Hall',
            style: GoogleFonts.jost(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: isDark ? Colors.grey[600] : Colors.grey[400],
              ),
              const SizedBox(width: 8),
              Text(
                '$dateStr • ${booking.slot.toUpperCase()}',
                style: GoogleFonts.jost(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          Divider(
            height: 32,
            color: isDark ? Colors.white.withValues(alpha: 0.1) : null,
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  booking.menuPackage?.name ?? 'Custom Package',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.jost(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.grey[800],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${booking.guestCount} Guests',
                style: GoogleFonts.jost(fontSize: 13, color: Colors.grey[500]),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.end,
            children: [
              _BookingActionChip(
                icon: Icons.visibility_outlined,
                label: 'Details',
                primaryColor: primaryColor,
                isDark: isDark,
                onTap: () => context.push('/bookings/${booking.id}'),
              ),
              if (booking.canStartChat || booking.hasChat)
                _BookingActionChip(
                  icon: booking.hasChat
                      ? Icons.mark_chat_unread_outlined
                      : Icons.chat_bubble_outline,
                  label: booking.hasChat ? 'Messages' : 'Start Chat',
                  primaryColor: primaryColor,
                  isDark: isDark,
                  onTap: () => context.push('/bookings/${booking.id}/chat'),
                ),
              if (receiptPayment != null &&
                  paymentStatus.toLowerCase() == 'pending_verification')
                _BookingActionChip(
                  icon: Icons.receipt_long_outlined,
                  label: 'Payment Proof',
                  primaryColor: primaryColor,
                  isDark: isDark,
                  onTap: () {
                    Navigator.of(context).push(
                      platformPageRoute(
                        context: context,
                        builder: (_) => ReceiptViewerScreen(
                          receiptUrl: receiptPayment.receiptUrl!,
                          title: 'Payment Proof',
                          subtitle:
                              'Reference ${receiptPayment.reference ?? '-'}',
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          if (booking.remainingAmount > 0 &&
              booking.status.trim().toLowerCase() == 'approved') ...[
            const SizedBox(height: 24),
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
                material: (_, _) => MaterialElevatedButtonData(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: isDark ? Colors.black : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                ),
                child: Text(
                  'Upload Payment Proof',
                  style: GoogleFonts.jost(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.black : Colors.white,
                  ),
                ),
              ),
            ),
          ] else if (booking.status.trim().toLowerCase() == 'approved') ...[
            const SizedBox(height: 24),
            Consumer(
              builder: (context, ref, _) {
                final reviewAsync = ref.watch(
                  bookingReviewProvider(booking.id),
                );
                return reviewAsync.when(
                  data: (review) => review == null
                      ? SizedBox(
                          width: double.infinity,
                          child: PlatformElevatedButton(
                            onPressed: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (context) =>
                                    RatingBottomSheet(booking: booking),
                              );
                            },
                            material: (_, _) => MaterialElevatedButtonData(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: surfaceColor,
                                foregroundColor: primaryColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(color: primaryColor),
                                ),
                                elevation: 0,
                              ),
                            ),
                            child: Text(
                              'Rate Experience',
                              style: GoogleFonts.jost(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: _BookingActionChip(
                            icon: Icons.delete_outline_rounded,
                            label: 'Remove Review',
                            primaryColor: isDark
                                ? Colors.red[300]!
                                : Colors.red[700]!,
                            isDark: isDark,
                            destructive: true,
                            onTap: () async {
                              final confirm = await showPlatformDialog<bool>(
                                context: context,
                                builder: (_) => PlatformAlertDialog(
                                  title: const Text('Delete Review?'),
                                  content: const Text(
                                    'Are you sure you want to remove your feedback?',
                                  ),
                                  actions: [
                                    PlatformDialogAction(
                                      child: PlatformText('Cancel'),
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                    ),
                                    PlatformDialogAction(
                                      child: PlatformText(
                                        'Delete',
                                        style: const TextStyle(
                                          color: Colors.red,
                                        ),
                                      ),
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                    ),
                                  ],
                                ),
                              );

                              if (confirm == true) {
                                await ref
                                    .read(reviewRepositoryProvider)
                                    .deleteReview(review.id);
                                ref.invalidate(
                                  bookingReviewProvider(booking.id),
                                );
                              }
                            },
                          ),
                        ),
                  loading: () =>
                      const Center(child: CupertinoActivityIndicator()),
                  error: (_, _) => const SizedBox.shrink(),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

enum BadgeType { booking, payment }

class _StatusBadge extends StatelessWidget {
  final String status;
  final BadgeType type;
  final bool isDark;
  const _StatusBadge({
    required this.status,
    required this.type,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color textColor;
    String label = status.replaceAll('_', ' ').toUpperCase();

    switch (status.toLowerCase()) {
      case 'pending':
      case 'pending_verification':
        bgColor = isDark
            ? Colors.orange.withValues(alpha: 0.1)
            : Colors.orange[50]!;
        textColor = isDark ? Colors.orange[400]! : Colors.orange[800]!;
        break;
      case 'approved':
      case 'confirmed':
      case 'paid':
      case 'verified':
        bgColor = isDark
            ? Colors.green.withValues(alpha: 0.1)
            : Colors.green[50]!;
        textColor = isDark ? Colors.green[400]! : Colors.green[800]!;
        break;
      case 'cancelled':
      case 'rejected':
      case 'unpaid':
        bgColor = isDark ? Colors.red.withValues(alpha: 0.1) : Colors.red[50]!;
        textColor = isDark ? Colors.red[400]! : Colors.red[800]!;
        break;
      default:
        bgColor = isDark
            ? Colors.grey.withValues(alpha: 0.1)
            : Colors.grey[100]!;
        textColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: textColor.withValues(alpha: 0.1)),
      ),
      child: Text(
        label,
        style: GoogleFonts.jost(
          fontSize: 9,
          fontWeight: FontWeight.w900,
          color: textColor,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _BookingActionChip extends StatelessWidget {
  const _BookingActionChip({
    required this.icon,
    required this.label,
    required this.primaryColor,
    required this.isDark,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final Color primaryColor;
  final bool isDark;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: primaryColor.withValues(
              alpha: destructive
                  ? (isDark ? 0.16 : 0.10)
                  : (isDark ? 0.18 : 0.08),
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: primaryColor.withValues(
                alpha: destructive
                    ? (isDark ? 0.32 : 0.18)
                    : (isDark ? 0.28 : 0.14),
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: primaryColor),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.jost(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
