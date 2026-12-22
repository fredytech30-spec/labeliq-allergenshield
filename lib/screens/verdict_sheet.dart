import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/allergen_db.dart';
import '../models/labeliq_models.dart';
import '../theme/labeliq_theme.dart';

/// Displays the deterministic Fail-Safe verdict modal sheet for a [ScanResult].
Future<void> showVerdictSheet(
  BuildContext context,
  ScanResult result, {
  required bool isEn,
  required VoidCallback onOpenAllergyCard,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: LabelIqColors.porcelain,
    builder: (BuildContext sheetContext) {
      return DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        expand: false,
        builder: (BuildContext context, ScrollController scrollController) {
          return _VerdictSheetContent(
            result: result,
            isEn: isEn,
            scrollController: scrollController,
            onOpenAllergyCard: () {
              Navigator.of(sheetContext).pop();
              onOpenAllergyCard();
            },
          );
        },
      );
    },
  );
}

class _VerdictSheetContent extends StatelessWidget {
  const _VerdictSheetContent({
    required this.result,
    required this.isEn,
    required this.scrollController,
    required this.onOpenAllergyCard,
  });

  final ScanResult result;
  final bool isEn;
  final ScrollController scrollController;
  final VoidCallback onOpenAllergyCard;

  @override
  Widget build(BuildContext context) {
    final _VerdictPalette palette = _paletteFor(result.overallVerdict, isEn);
    final List<({String member, TriggeredRule rule})> allTriggers =
        <({String member, TriggeredRule rule})>[];
    for (final ProfileVerdict pv in result.profileVerdicts) {
      for (final TriggeredRule rule in pv.triggers) {
        allTriggers.add((member: pv.profileName, rule: rule));
      }
    }

    return Column(
      children: <Widget>[
        const SizedBox(height: 10),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: LabelIqColors.strongBorder,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        Expanded(
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            children: <Widget>[
              _buildVerdictHero(palette),
              const SizedBox(height: 16),
              _buildProductMetaCard(),
              const SizedBox(height: 16),
              _buildFamilyBreakdown(),
              if (allTriggers.isNotEmpty) ...<Widget>[
                const SizedBox(height: 18),
                _sectionEyebrow(
                  isEn ? 'DETECTED TRIGGERS' : 'DÉCLENCHEURS DÉTECTÉS',
                ),
                const SizedBox(height: 10),
                ...allTriggers.map(_buildTriggerCard),
              ],
              if (result.translatedText != null &&
                  result.translatedText!.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 18),
                _buildTranslationCard(),
              ],
              if (result.alternatives.isNotEmpty) ...<Widget>[
                const SizedBox(height: 18),
                _sectionEyebrow(
                  isEn ? 'SAFER ALTERNATIVES' : 'ALTERNATIVES PLUS SÛRES',
                ),
                const SizedBox(height: 10),
                ...result.alternatives.map(_buildAlternativeCard),
              ],
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _copyShareAlert(context),
                      icon: const Icon(Icons.ios_share_rounded, size: 17),
                      label: Text(isEn ? 'Share Alert' : 'Partager Alerte'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onOpenAllergyCard,
                      icon: const Icon(Icons.translate_rounded, size: 17),
                      label: Text(
                        isEn ? 'Allergy Card' : 'Carte Allergies',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildDisclaimer(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVerdictHero(_VerdictPalette palette) {
    final int confidencePct = (result.ocrConfidence * 100).round();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border, width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _VerdictGeometryBadge(
            level: result.overallVerdict,
            color: palette.ink,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      palette.label,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: palette.ink,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xCCFFFFFF),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: palette.border),
                      ),
                      child: Text(
                        'OCR $confidencePct%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: palette.ink,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  palette.subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: palette.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductMetaCard() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: LabelIqColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LabelIqColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            result.productName,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: LabelIqColors.forest,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${result.brand} · ${result.category} · ${result.detectedLang}',
            style: const TextStyle(
              fontSize: 12,
              color: LabelIqColors.mutedInk,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${isEn ? 'Source' : 'Source'} : ${result.source}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: LabelIqColors.subtleInk,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFamilyBreakdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionEyebrow(
          isEn ? 'FAMILY VERDICT BREAKDOWN' : 'VERDICT PAR MEMBRE',
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: result.profileVerdicts.map((ProfileVerdict pv) {
            final _VerdictPalette p = _paletteFor(pv.verdict, isEn);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: p.bg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(p.smallIcon, size: 15, color: p.ink),
                  const SizedBox(width: 6),
                  Text(
                    '${pv.profileName} · ${p.shortTag}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
            );
          }).toList(growable: false),
        ),
      ],
    );
  }

  Widget _buildTriggerCard(({String member, TriggeredRule rule}) entry) {
    final bool isDanger = entry.rule.isDanger;
    final Color bg = isDanger ? LabelIqColors.dangerBg : LabelIqColors.amberBg;
    final Color ink =
        isDanger ? LabelIqColors.dangerInk : LabelIqColors.amberInk;
    final Color border =
        isDanger ? LabelIqColors.dangerBorder : LabelIqColors.amberBorder;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LabelIqColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  entry.member,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entry.rule.label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: LabelIqColors.forest,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: LabelIqColors.linen,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${isEn ? 'Matched' : 'Détecté'} : "${entry.rule.matchedIngredient}"',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: LabelIqColors.forest,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            entry.rule.explanation,
            style: const TextStyle(
              fontSize: 13,
              height: 1.42,
              color: LabelIqColors.mutedInk,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTranslationCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LabelIqColors.linen,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LabelIqColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _sectionEyebrow(
            isEn ? 'ORIGINAL & TRANSLATED TEXT' : 'TEXTE ORIGINAL & TRADUIT',
          ),
          const SizedBox(height: 8),
          Text(
            result.rawText,
            style: const TextStyle(
              fontSize: 12,
              color: LabelIqColors.mutedInk,
              height: 1.4,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(),
          ),
          Text(
            result.translatedText!,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: LabelIqColors.forest,
              height: 1.42,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlternativeCard(SafeAlternative alt) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LabelIqColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LabelIqColors.safeBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: LabelIqColors.safeBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.check_rounded,
              color: LabelIqColors.safeInk,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  alt.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: LabelIqColors.forest,
                  ),
                ),
                Text(
                  alt.brand,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: LabelIqColors.safeInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  alt.reason,
                  style: const TextStyle(
                    fontSize: 12,
                    color: LabelIqColors.mutedInk,
                    height: 1.38,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDisclaimer() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: LabelIqColors.linen,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LabelIqColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: LabelIqColors.mutedInk,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isEn
                  ? 'Informational tool only — not a medical device. Always verify physical product packaging and consult a physician for severe allergies or prescriptions.'
                  : 'Outil d’aide informatif uniquement — ne constitue pas un dispositif médical. Vérifiez toujours l’emballage physique et consultez un médecin en cas d’allergie sévère.',
              style: const TextStyle(
                fontSize: 11,
                height: 1.4,
                color: LabelIqColors.mutedInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyShareAlert(BuildContext context) async {
    final StringBuffer buffer = StringBuffer()
      ..writeln('LabelIQ Safety Alert — ${result.productName} (${result.brand})')
      ..writeln('Verdict: ${result.overallVerdict.name.toUpperCase()}');
    for (final ProfileVerdict pv in result.profileVerdicts) {
      final String detail = pv.triggers.isEmpty
          ? pv.verdict.name.toUpperCase()
          : pv.triggers
              .map((TriggeredRule t) => '${t.label} [${t.matchedIngredient}]')
              .join(', ');
      buffer.writeln('- ${pv.profileName}: $detail');
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString().trim()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEn
                ? 'Family alert copied to clipboard.'
                : 'Alerte famille copiée dans le presse-papiers.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _sectionEyebrow(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.9,
        color: LabelIqColors.subtleInk,
      ),
    );
  }
}

class _VerdictPalette {
  const _VerdictPalette({
    required this.bg,
    required this.ink,
    required this.border,
    required this.label,
    required this.shortTag,
    required this.subtitle,
    required this.smallIcon,
  });

  final Color bg;
  final Color ink;
  final Color border;
  final String label;
  final String shortTag;
  final String subtitle;
  final IconData smallIcon;
}

_VerdictPalette _paletteFor(VerdictLevel level, bool isEn) {
  switch (level) {
    case VerdictLevel.safe:
      return _VerdictPalette(
        bg: LabelIqColors.safeBg,
        ink: LabelIqColors.safeInk,
        border: LabelIqColors.safeBorder,
        label: isEn ? 'SAFE FOR FAMILY' : 'SÛR POUR LA FAMILLE',
        shortTag: isEn ? 'Safe' : 'Sûr',
        subtitle: isEn
            ? 'No monitored allergens, INCI triggers, or drug interactions found.'
            : 'Aucun allergène, irritant INCI ou interaction détecté.',
        smallIcon: Icons.verified_user_rounded,
      );
    case VerdictLevel.caution:
      return _VerdictPalette(
        bg: LabelIqColors.amberBg,
        ink: LabelIqColors.amberInk,
        border: LabelIqColors.amberBorder,
        label: isEn ? 'CAUTION ADVISED' : 'PRUDENCE REQUISE',
        shortTag: isEn ? 'Caution' : 'Prudence',
        subtitle: isEn
            ? 'Contains potential sensitizers, traces, or moderate watch ingredients.'
            : 'Contient des traces, sensibilisants ou ingrédients à surveiller.',
        smallIcon: Icons.warning_amber_rounded,
      );
    case VerdictLevel.danger:
      return _VerdictPalette(
        bg: LabelIqColors.dangerBg,
        ink: LabelIqColors.dangerInk,
        border: LabelIqColors.dangerBorder,
        label: isEn ? 'DO NOT USE / AVOID' : 'DANGER — À ÉVITER',
        shortTag: isEn ? 'Avoid' : 'Danger',
        subtitle: isEn
            ? 'Direct allergen, strict trace, pregnancy, or medication conflict detected.'
            : 'Allergène direct, trace stricte, risque grossesse ou interaction détectée.',
        smallIcon: Icons.dangerous_rounded,
      );
    case VerdictLevel.unverified:
      return _VerdictPalette(
        bg: LabelIqColors.amberBg,
        ink: LabelIqColors.amberInk,
        border: LabelIqColors.amberBorder,
        label: isEn ? 'UNVERIFIED — CHECK LABEL' : 'NON VÉRIFIÉ — CONTRÔLER',
        shortTag: isEn ? 'Unverified' : 'Incertain',
        subtitle: isEn
            ? 'Fail-Safe active: OCR confidence below 85% or ingredients incomplete.'
            : 'Fail-Safe actif : confiance OCR < 85 % ou liste d’ingrédients incomplète.',
        smallIcon: Icons.help_outline_rounded,
      );
  }
}

/// Colorblind-safe geometric emblem paired with verdict semantics:
/// Shield+Check (safe), Triangle+! (caution/unverified), Octagon+X (danger).
class _VerdictGeometryBadge extends StatelessWidget {
  const _VerdictGeometryBadge({
    required this.level,
    required this.color,
  });

  final VerdictLevel level;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (level == VerdictLevel.danger) {
      return SizedBox(
        width: 48,
        height: 48,
        child: CustomPaint(
          painter: _OctagonPainter(color: color),
          child: const Center(
            child: Icon(Icons.close_rounded, color: Colors.white, size: 24),
          ),
        ),
      );
    }
    if (level == VerdictLevel.safe) {
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(
          Icons.verified_user_rounded,
          color: Colors.white,
          size: 25,
        ),
      );
    }
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        level == VerdictLevel.caution
            ? Icons.warning_amber_rounded
            : Icons.help_outline_rounded,
        color: Colors.white,
        size: 26,
      ),
    );
  }
}

class _OctagonPainter extends CustomPainter {
  const _OctagonPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final Path path = Path();
    final double cx = size.width / 2;
    final double cy = size.height / 2;
    final double r = math.min(cx, cy);
    for (int i = 0; i < 8; i++) {
      final double angle = (math.pi / 8) + (i * math.pi / 4);
      final double x = cx + r * math.cos(angle);
      final double y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _OctagonPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// 5-language translatable restaurant waiter allergy card (`FR`, `EN`, `JA`, `ES`, `DE`).
Future<void> showAllergyCardDialog(
  BuildContext context,
  List<HealthProfile> profiles,
) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return _AllergyCardDialog(profiles: profiles);
    },
  );
}

class _AllergyCardDialog extends StatefulWidget {
  const _AllergyCardDialog({required this.profiles});

  final List<HealthProfile> profiles;

  @override
  State<_AllergyCardDialog> createState() => _AllergyCardDialogState();
}

class _AllergyCardDialogState extends State<_AllergyCardDialog> {
  static const List<String> _langs = <String>['FR', 'EN', 'JA', 'ES', 'DE'];
  String _lang = 'JA';

  static const Map<String, Map<String, String>> _copy =
      <String, Map<String, String>>{
    'FR': <String, String>{
      'title': 'CARTE ALLERGIES RESTAURANT',
      'headline':
          'Bonjour, un membre de notre table souffre d’allergies sévères.',
      'body':
          'Merci de vérifier que nos plats ne contiennent AUCUN de ces ingrédients ni huile/bouillon dérivé :',
      'strict':
          'Attention : même des traces ou ustensiles partagés peuvent provoquer une réaction.',
      'thanks': 'Merci beaucoup pour votre vigilance.',
    },
    'EN': <String, String>{
      'title': 'RESTAURANT ALLERGY CARD',
      'headline': 'Hello, someone at our table has severe food allergies.',
      'body':
          'Please confirm our dishes contain NONE of these ingredients, oils, or broths:',
      'strict':
          'Strict note: cross-contamination or shared fryers/utensils can trigger a reaction.',
      'thanks': 'Thank you very much for keeping us safe.',
    },
    'JA': <String, String>{
      'title': 'アレルギー対応カード',
      'headline': 'こんにちは。重い食物アレルギーがあります。',
      'body': '以下の食材・出汁（だし）・油を含まない料理か確認していただけますか：',
      'strict': 'ご注意：微量の混入や同じ調理器具・揚げ油でも症状が出ることがあります。',
      'thanks': 'ご配慮いただきありがとうございます。',
    },
    'ES': <String, String>{
      'title': 'TARJETA DE ALERGIAS',
      'headline': 'Hola, una persona en nuestra mesa tiene alergias graves.',
      'body':
          'Por favor confirme que los platos no contienen NINGUNO de estos ingredientes ni aceites:',
      'strict':
          'Importante: las trazas o utensilios compartidos también pueden causar una reacción.',
      'thanks': 'Muchas gracias por su ayuda.',
    },
    'DE': <String, String>{
      'title': 'ALLERGIE-KARTE FÜR RESTAURANTS',
      'headline': 'Hallo, an unserem Tisch bestehen schwere Allergien.',
      'body':
          'Bitte prüfen Sie, dass unsere Gerichte KEINE der folgenden Zutaten oder Öle enthalten:',
      'strict':
          'Wichtig: Auch Spuren oder gemeinsam genutzte Kochutensilien können eine Reaktion auslösen.',
      'thanks': 'Vielen Dank für Ihre Sorgfalt.',
    },
  };

  static const Map<String, Map<String, String>> _allergenNames =
      <String, Map<String, String>>{
    'peanut': <String, String>{
      'FR': 'Arachides / Cacahuètes',
      'EN': 'Peanuts',
      'JA': '落花生（ピーナッツ）',
      'ES': 'Cacahuetes / Maní',
      'DE': 'Erdnüsse',
    },
    'milk': <String, String>{
      'FR': 'Lait / Produits laitiers',
      'EN': 'Milk / Dairy',
      'JA': '乳・乳製品',
      'ES': 'Leche / Lácteos',
      'DE': 'Milch / Milchprodukte',
    },
    'egg': <String, String>{
      'FR': 'Œufs',
      'EN': 'Eggs',
      'JA': '卵（たまご）',
      'ES': 'Huevos',
      'DE': 'Eier',
    },
    'soy': <String, String>{
      'FR': 'Soja',
      'EN': 'Soy',
      'JA': '大豆（醤油・味噌）',
      'ES': 'Soja',
      'DE': 'Soja',
    },
    'gluten': <String, String>{
      'FR': 'Gluten / Blé',
      'EN': 'Gluten / Wheat',
      'JA': '小麦・グルテン',
      'ES': 'Gluten / Trigo',
      'DE': 'Gluten / Weizen',
    },
    'tree_nuts': <String, String>{
      'FR': 'Fruits à coque',
      'EN': 'Tree Nuts',
      'JA': 'ナッツ類',
      'ES': 'Frutos secos',
      'DE': 'Schalenfrüchte / Nüsse',
    },
    'crustaceans': <String, String>{
      'FR': 'Crustacés / Crevettes',
      'EN': 'Shellfish / Shrimp',
      'JA': '甲殻類（えび・かに）',
      'ES': 'Mariscos / Crustáceos',
      'DE': 'Krebstiere / Garnelen',
    },
    'sesame': <String, String>{
      'FR': 'Sésame',
      'EN': 'Sesame',
      'JA': 'ごま（胡麻）',
      'ES': 'Sésamo',
      'DE': 'Sesam',
    },
  };

  @override
  Widget build(BuildContext context) {
    final List<HealthProfile> active =
        widget.profiles.where((HealthProfile p) => p.active).toList();
    final Set<String> activeAllergens = <String>{
      for (final HealthProfile p in active) ...p.allergens,
    };
    final bool hasStrictTraces = active.any((HealthProfile p) => p.strictTraces);
    final Map<String, String> t = _copy[_lang]!;

    final List<String> translatedAllergens = activeAllergens.isEmpty
        ? <String>[
            _allergenNames['peanut']![_lang]!,
            _allergenNames['egg']![_lang]!,
          ]
        : activeAllergens.map((String id) {
            return _allergenNames[id]?[_lang] ??
                ruleDefinitionById[id]?.label ??
                id;
          }).toList(growable: false);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      t['title']!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: LabelIqColors.dangerInk,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _langs.map((String code) {
                  final bool selected = code == _lang;
                  return ChoiceChip(
                    label: Text(code),
                    selected: selected,
                    onSelected: (_) => setState(() => _lang = code),
                    selectedColor: LabelIqColors.forest,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : LabelIqColors.forest,
                    ),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: LabelIqColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: LabelIqColors.dangerBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      t['headline']!,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        color: LabelIqColors.forest,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t['body']!,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: LabelIqColors.mutedInk,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: translatedAllergens.map((String item) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: LabelIqColors.dangerBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: LabelIqColors.dangerBorder,
                            ),
                          ),
                          child: Text(
                            item,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: LabelIqColors.dangerInk,
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    ),
                    if (hasStrictTraces) ...<Widget>[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: LabelIqColors.amberBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: LabelIqColors.amberBorder),
                        ),
                        child: Text(
                          t['strict']!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: LabelIqColors.amberInk,
                            height: 1.38,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      t['thanks']!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: LabelIqColors.botanical,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final String text =
                        '${t['headline']!}\n${t['body']!}\n- ${translatedAllergens.join('\n- ')}\n${t['thanks']!}';
                    await Clipboard.setData(ClipboardData(text: text));
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Allergy card ($_lang) copied.'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: Text('Copy ($_lang)'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
