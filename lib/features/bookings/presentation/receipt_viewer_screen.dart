import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:google_fonts/google_fonts.dart';

class ReceiptViewerScreen extends StatelessWidget {
  const ReceiptViewerScreen({
    super.key,
    required this.receiptUrl,
    this.title = 'Payment Proof',
    this.subtitle,
  });

  final String receiptUrl;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return PlatformScaffold(
      backgroundColor: Colors.black,
      appBar: PlatformAppBar(
        backgroundColor: Colors.black,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.jost(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                style: GoogleFonts.jost(
                  fontSize: 12,
                  color: Colors.white70,
                ),
              ),
          ],
        ),
      ),
      body: InteractiveViewer(
        minScale: 0.8,
        maxScale: 4,
        child: Center(
          child: CachedNetworkImage(
            imageUrl: receiptUrl,
            fit: BoxFit.contain,
            placeholder: (context, url) =>
                const PlatformCircularProgressIndicator(),
            errorWidget: (context, url, error) => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Unable to load this payment proof right now.',
                textAlign: TextAlign.center,
                style: GoogleFonts.jost(color: Colors.white70),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
