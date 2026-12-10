import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class BrandLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool lightText;

  const BrandLogo({
    super.key,
    this.size = 44,
    this.showText = true,
    this.lightText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.24),
          child: SizedBox(
            width: size,
            height: size,
            child: Image.asset(
              'assets/icon/app_icon.png',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: AppColors.navy,
                alignment: Alignment.center,
                child: Icon(
                  Icons.route_rounded,
                  color: AppColors.emeraldBright,
                  size: size * 0.6,
                ),
              ),
            ),
          ),
        ),
        if (showText) ...[
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'LINE LAND',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: size * 0.42,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                    color: lightText ? Colors.white : AppColors.navy,
                  ),
                ),
                Text(
                  'إدارة مكاتب الدليفري',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: (size * 0.25).clamp(10, 13),
                    fontWeight: FontWeight.w500,
                    color: lightText
                        ? Colors.white70
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
