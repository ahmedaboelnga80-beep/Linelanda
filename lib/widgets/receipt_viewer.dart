import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/seed_data.dart';
import '../models/app_models.dart';
import '../theme/app_theme.dart';
import 'status_badges.dart';

class ReceiptPreviewWidget extends StatelessWidget {
  final TopUpRequest request;
  final String recipientPhone;
  final double height;
  final bool allowZoomDialog;

  const ReceiptPreviewWidget({
    super.key,
    required this.request,
    required this.recipientPhone,
    this.height = 170,
    this.allowZoomDialog = true,
  });

  Uint8List? _tryDecodeBytes() {
    final raw = request.screenshotBase64;
    if (raw == null || raw.isEmpty || raw == SeedData.demoReceiptMarker) {
      return null;
    }
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _tryDecodeBytes();

    final content = bytes != null
        ? ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              bytes,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _buildFallbackCard(),
            ),
          )
        : _buildDemoReceiptCard();

    if (!allowZoomDialog) return content;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _openFullScreen(context, bytes),
      child: Stack(
        children: [
          content,
          Positioned(
            left: 8,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.68),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.zoom_in_rounded, color: Colors.white, size: 15),
                  SizedBox(width: 4),
                  Text(
                    'تكبير الإيصال',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDemoReceiptCard() {
    final isInstaPay = request.method == TopUpMethod.instaPay;
    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isInstaPay
              ? [const Color(0xFF3B0764), const Color(0xFF6D28D9)]
              : [const Color(0xFF991B1B), const Color(0xFFDC2626)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isInstaPay ? 'InstaPay Receipt' : 'Vodafone Cash',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'نموذج إيصال تجريبي',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'تم التحويل بنجاح • ${formatEgp(request.amount)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'إلى الرقم: $recipientPhone',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              if (request.senderPhoneOrRef.isNotEmpty)
                Text(
                  'من: ${request.senderPhoneOrRef}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
            ],
          ),
          Text(
            'التوقيت: ${formatArabicDateTime(request.createdAt)}',
            style: const TextStyle(color: Colors.white60, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackCard() {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image_not_supported_outlined,
              color: AppColors.textMuted, size: 32),
          SizedBox(height: 6),
          Text('تعذر عرض صورة الإيصال',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }

  void _openFullScreen(BuildContext context, Uint8List? bytes) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.navy,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'إيصال ${request.officeName} (${formatEgp(request.amount)})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            Flexible(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 520),
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: bytes != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(bytes, fit: BoxFit.contain),
                        )
                      : _buildDemoReceiptCard(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
