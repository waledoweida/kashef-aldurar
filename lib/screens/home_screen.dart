import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../features.dart';
import '../home/prayer_home_card.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'feature_router.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // 3 كروت في الصف زي التصميم، و2 بس في الموبايلات الصغيرة عشان الكلام مايتقصش
    final columns = width < 340 ? 2 : 3;
    return Scaffold(
      appBar: AppBar(
        title: Text(S.t('app_name'), style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: S.t('settings'),
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: CustomScrollView(slivers: [
        // مواقيت الصلاة فوق خالص، وتحتها «ابدأ الأذكار» لما ييجي وقتها
        const SliverPadding(
          padding: EdgeInsets.fromLTRB(14, 8, 14, 18),
          sliver: SliverToBoxAdapter(child: PrayerHomeSection()),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Center(child: GoldBanner(S.t('home_header'))),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
          sliver: SliverGrid.builder(
            itemCount: features.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              // ارتفاع ثابت بدل نسبة: النسبة كانت بتخلي الكارت أقصر من محتواه في الموبايلات الضيقة.
              // وبيكبر مع خط الموبايل الكبير، عشان العنوان والسطر الصغير مايخرجوش برّه الكارت.
              mainAxisExtent: 184 * (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 1.6),
            ),
            itemBuilder: (context, i) => FeatureCard(feature: features[i]),
          ),
        ),
      ]),
    );
  }
}

class FeatureCard extends StatelessWidget {
  final Feature feature;
  const FeatureCard({super.key, required this.feature});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: ValueKey('card_${feature.id}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          // كل فتحة ميزة بتتعدّ للوحة التحكم من نفس المكان، فمفيش ميزة تتنسي
          Analytics.feature(feature.id);
          Navigator.push(context, MaterialPageRoute(builder: (_) => screenFor(feature, AppScope.of(context))));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [AppColors.green, AppColors.greenDark]),
                border: Border.all(color: AppColors.gold, width: 2.5),
                boxShadow: [
                  BoxShadow(color: AppColors.gold.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))
                ],
              ),
              child: Icon(feature.icon, color: AppColors.goldLight, size: 30),
            ),
            const SizedBox(height: 12),
            Text(
              S.t(feature.titleKey),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              S.t(feature.subtitleKey),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ]),
        ),
      ),
    );
  }
}
