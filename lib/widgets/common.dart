import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme.dart';

/// سطر «بيتحمّل…» الموحّد: أي ميزة بتحمّل ملف أول مرة بتعرضه بنفس الشكل
class DownloadLine extends StatelessWidget {
  final double? progress;
  const DownloadLine({super.key, this.progress});

  @override
  Widget build(BuildContext context) {
    final pct = progress == null ? '' : ' ${(progress! * 100).round()}%';
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        LinearProgressIndicator(value: progress, color: AppColors.gold, minHeight: 6, borderRadius: BorderRadius.circular(6)),
        const SizedBox(height: 8),
        Text('${S.t('downloading')}$pct'),
      ]),
    );
  }
}

/// رسالة «مفيش نت» الموحّدة، ومعاها زرار «جرّب تاني»
class OfflineMessage extends StatelessWidget {
  final String messageKey;
  final VoidCallback? onRetry;
  const OfflineMessage({super.key, this.messageKey = 'offline_needed', this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.textMuted),
        const SizedBox(height: 12),
        Text(S.t(messageKey), textAlign: TextAlign.center),
        if (onRetry != null) ...[
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: Text(S.t('retry'))),
        ],
      ]),
    );
  }
}

/// العنوان الدهبي على شكل لافتة زي تصميم الرئيسية
class GoldBanner extends StatelessWidget {
  final String text;
  const GoldBanner(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.greenDark, AppColors.green, AppColors.greenDark]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.gold, width: 2.5),
        boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.35), blurRadius: 12)],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.brightness_7_rounded, color: AppColors.goldLight, size: 16),
        const SizedBox(width: 10),
        // FittedBox: مع خط الموبايل الكبير الكلام بيصغر شوية بدل ما يخرج برّه اللافتة
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(width: 10),
        const Icon(Icons.brightness_7_rounded, color: AppColors.goldLight, size: 16),
      ]),
    );
  }
}
