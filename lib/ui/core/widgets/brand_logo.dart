import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';

/// Resolves genuine official brand logos for Indonesian banks, e-wallets,
/// investment platforms, popular subscription apps, and retail shops.
class BrandLogoHelper {
  static String? assetPathForName(String? rawName) {
    if (rawName == null || rawName.trim().isEmpty) return null;
    final lower = rawName.toLowerCase();

    // Banks & Digital Banks
    if (lower.contains('blu')) return 'assets/logos/blu.png';
    if (lower.contains('bca')) return 'assets/logos/bca.png';
    if (lower.contains('bri')) return 'assets/logos/bri.png';
    if (lower.contains('bni')) return 'assets/logos/bni.png';
    if (lower.contains('mandiri')) return 'assets/logos/mandiri.png';
    if (lower.contains('bsi') || lower.contains('syariah')) {
      return 'assets/logos/bsi.png';
    }
    if (lower.contains('jago')) return 'assets/logos/jago.png';
    if (lower.contains('seabank')) return 'assets/logos/seabank.png';
    if (lower.contains('cimb')) return 'assets/logos/cimb.png';

    // E-Wallets
    if (lower.contains('gopay')) return 'assets/logos/gopay.png';
    if (lower.contains('dana')) return 'assets/logos/dana.png';
    if (lower.contains('ovo')) return 'assets/logos/ovo.png';
    if (lower.contains('shopee') || lower == 'spay') {
      return 'assets/logos/shopeepay.png';
    }
    if (lower.contains('linkaja')) return 'assets/logos/linkaja.png';

    // Investments & Gold
    if (lower.contains('bibit')) return 'assets/logos/bibit.png';
    if (lower.contains('stockbit')) return 'assets/logos/stockbit.png';
    if (lower.contains('ajaib')) return 'assets/logos/ajaib.png';
    if (lower.contains('pluang')) return 'assets/logos/pluang.png';
    if (lower.contains('emas') ||
        lower.contains('pegadaian') ||
        lower.contains('antam') ||
        lower.contains('gold')) {
      return 'assets/logos/emas.png';
    }

    // Subscriptions, Bills & AI
    if (lower.contains('google ai') ||
        lower.contains('gemini') ||
        lower.contains('google one')) {
      return 'assets/logos/google_ai.png';
    }
    if (lower.contains('claude') || lower.contains('anthropic')) {
      return 'assets/logos/claude.png';
    }
    if (lower.contains('chatgpt') || lower.contains('openai')) {
      return 'assets/logos/chatgpt.png';
    }
    if (lower.contains('cursor')) return 'assets/logos/cursor.png';
    if (lower.contains('github') || lower.contains('copilot')) {
      return 'assets/logos/github.png';
    }
    if (lower.contains('netflix')) return 'assets/logos/netflix.png';
    if (lower.contains('youtube')) return 'assets/logos/youtube.png';
    if (lower.contains('spotify')) return 'assets/logos/spotify.png';
    if (lower.contains('apple music')) return 'assets/logos/apple_music.png';
    if (lower.contains('disney')) return 'assets/logos/disney.png';
    if (lower.contains('prime')) return 'assets/logos/prime.png';
    if (lower.contains('vidio')) return 'assets/logos/vidio.png';
    if (lower.contains('adobe') || lower.contains('creative cloud')) {
      return 'assets/logos/adobe.png';
    }
    if (lower.contains('figma')) return 'assets/logos/figma.png';
    if (lower.contains('canva')) return 'assets/logos/canva.png';
    if (lower.contains('dropbox')) return 'assets/logos/dropbox.png';
    if (lower.contains('1password') || lower.contains('onepassword')) {
      return 'assets/logos/onepassword.png';
    }
    if (lower.contains('xbox')) return 'assets/logos/xbox.png';
    if (lower.contains('playstation') || lower.contains('ps plus')) {
      return 'assets/logos/playstation.png';
    }
    if (lower.contains('duolingo')) return 'assets/logos/duolingo.png';
    if (lower.contains('zoom')) return 'assets/logos/zoom.png';
    if (lower.contains('telkomsel') || lower.contains('indihome')) {
      return 'assets/logos/telkomsel.png';
    }
    if (lower.contains('biznet')) return 'assets/logos/biznet.png';
    if (lower.contains('pln') || lower.contains('listrik')) {
      return 'assets/logos/pln.png';
    }
    if (lower.contains('prudential') || lower.contains('asuransi')) {
      return 'assets/logos/prudential.png';
    }
    if (lower.contains('microsoft') || lower.contains('office 365')) {
      return 'assets/logos/microsoft365.png';
    }
    if (lower.contains('notion')) return 'assets/logos/notion.png';
    if (lower.contains('icloud') || lower.contains('apple')) {
      return 'assets/logos/icloud.png';
    }

    // Retail Shops
    if (lower.contains('indomaret') || lower == 'indo') {
      return 'assets/logos/indomaret.png';
    }
    if (lower.contains('alfamart') || lower == 'alfa') {
      return 'assets/logos/alfamart.png';
    }
    if (lower.contains('pertamina') || lower.contains('spbu')) {
      return 'assets/logos/pertamina.png';
    }

    return null;
  }

  /// Returns crisp white-knockout card artwork where standard monochrome srcIn
  /// would fill inner icon cutouts (e.g. GoPay wallet & DANA ribbon).
  static String? cardLogoPathForCode(String code) {
    if (code == 'gopay') return 'assets/logos/gopay_white.png';
    if (code == 'dana') return 'assets/logos/dana_white.png';
    return assetPathForName(code);
  }
}

class BrandLogoWidget extends StatelessWidget {
  const BrandLogoWidget({
    super.key,
    required this.name,
    this.height = 22,
    this.maxWidth = 76,
    this.badgeBackground,
    this.fallbackIcon = SolarIconsOutline.shop,
    this.fallbackColor = Colors.white,
  });

  final String name;
  final double height;
  final double maxWidth;
  final Color? badgeBackground;
  final IconData fallbackIcon;
  final Color fallbackColor;

  @override
  Widget build(BuildContext context) {
    final path = BrandLogoHelper.assetPathForName(name);
    if (path == null) {
      return Icon(fallbackIcon, size: height, color: fallbackColor);
    }

    final img = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height, maxWidth: maxWidth),
      child: Image.asset(
        path,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) =>
            Icon(fallbackIcon, size: height, color: fallbackColor),
      ),
    );

    if (badgeBackground == null) return img;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: badgeBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: img,
    );
  }
}
