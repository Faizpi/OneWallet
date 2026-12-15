import 'dart:math' as math;
import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../domain/models/wallet_models.dart';
import '../theme/one_wallet_theme.dart';

/// Soft organic diagonal volumetric silk light & shadow canvas (adapts cleanly to Dark & Light!).
class DiagonalAmbientCanvas extends StatelessWidget {
  const DiagonalAmbientCanvas({
    super.key,
    required this.child,
    this.mood = BookMoodTint.midnightBlue,
    this.intensity = 1.0,
    this.borderRadius,
  });

  final Widget child;
  final BookMoodTint mood;
  final double intensity;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final content = CustomPaint(
      painter: _DiagonalSilkPainter(
        highlight: mood.highlightFor(p.isLight),
        midtone: mood.midtoneFor(p.isLight),
        baseCanvas: p.bgCanvas,
        vignetteBase: p.bgPitch,
        isLight: p.isLight,
        intensity: intensity,
      ),
      child: child,
    );

    if (borderRadius == null) return content;
    return ClipRRect(borderRadius: borderRadius!, child: content);
  }
}

class _DiagonalSilkPainter extends CustomPainter {
  _DiagonalSilkPainter({
    required this.highlight,
    required this.midtone,
    required this.baseCanvas,
    required this.vignetteBase,
    required this.isLight,
    required this.intensity,
  });

  final Color highlight;
  final Color midtone;
  final Color baseCanvas;
  final Color vignetteBase;
  final bool isLight;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final basePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(baseCanvas, highlight, (isLight ? 0.85 : 0.78) * intensity)!,
          Color.lerp(baseCanvas, midtone, (isLight ? 0.76 : 0.88) * intensity)!,
          baseCanvas,
        ],
        stops: const [0.0, 0.56, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    void drawFold({
      required Offset center,
      required double width,
      required double height,
      required double angle,
      required Color color,
      required double blurSigma,
    }) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      final paint = Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurSigma);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: width, height: height),
        paint,
      );
      canvas.restore();
    }

    drawFold(
      center: Offset(size.width * 0.58, size.height * 0.24),
      width: size.width * 0.62,
      height: size.height * 0.92,
      angle: -0.44,
      color: highlight.withValues(alpha: (isLight ? 0.58 : 0.44) * intensity),
      blurSigma: 54,
    );

    drawFold(
      center: Offset(size.width * 0.14, size.height * 0.48),
      width: size.width * 0.44,
      height: size.height * 0.80,
      angle: -0.40,
      color: midtone.withValues(alpha: (isLight ? 0.62 : 0.48) * intensity),
      blurSigma: 48,
    );

    drawFold(
      center: Offset(size.width * 0.34, size.height * 0.62),
      width: size.width * 0.34,
      height: size.height * 0.85,
      angle: -0.42,
      color: (isLight ? Colors.white : vignetteBase)
          .withValues(alpha: (isLight ? 0.55 : 0.50) * intensity),
      blurSigma: 44,
    );

    drawFold(
      center: Offset(size.width * 0.92, size.height * 0.55),
      width: size.width * 0.30,
      height: size.height * 0.80,
      angle: -0.38,
      color: (isLight ? highlight : vignetteBase)
          .withValues(alpha: (isLight ? 0.38 : 0.45) * intensity),
      blurSigma: 38,
    );

    final vignette = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.transparent,
          vignetteBase.withValues(alpha: isLight ? 0.16 : 0.35),
          vignetteBase.withValues(alpha: isLight ? 0.34 : 0.65),
        ],
        stops: const [0.58, 0.85, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, vignette);
  }

  @override
  bool shouldRepaint(covariant _DiagonalSilkPainter oldDelegate) {
    return oldDelegate.highlight != highlight ||
        oldDelegate.midtone != midtone ||
        oldDelegate.isLight != isLight ||
        oldDelegate.intensity != intensity;
  }
}

/// Interactive Blue Star mascot with optional smooth gentle float & tap spring bounce.
class StarMascot extends StatefulWidget {
  const StarMascot({
    super.key,
    this.size = 44,
    this.withFocusGlow = false,
    this.opacity = 1.0,
    this.angle = 0.0,
    this.animateFloat = false,
  });

  final double size;
  final bool withFocusGlow;
  final double opacity;
  final double angle;
  final bool animateFloat;

  @override
  State<StarMascot> createState() => _StarMascotState();
}

class _StarMascotState extends State<StarMascot>
    with SingleTickerProviderStateMixin {
  AnimationController? _floatCtrl;

  @override
  void initState() {
    super.initState();
    if (widget.animateFloat) {
      _floatCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 3400),
      )..repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant StarMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animateFloat && _floatCtrl == null) {
      _floatCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 3400),
      )..repeat(reverse: true);
    } else if (!widget.animateFloat && _floatCtrl != null) {
      _floatCtrl?.dispose();
      _floatCtrl = null;
    }
  }

  @override
  void dispose() {
    _floatCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget image = Image.asset(
      'assets/images/mascot_star.png',
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );

    if (widget.angle != 0.0) {
      image = Transform.rotate(angle: widget.angle, child: image);
    }

    if (widget.opacity < 1.0) {
      image = Opacity(opacity: widget.opacity, child: image);
    }

    if (widget.withFocusGlow) {
      image = Container(
        width: widget.size * 1.16,
        height: widget.size * 1.16,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: OneWalletColors.accentStarBlue.withValues(alpha: 0.26),
              blurRadius: widget.size * 0.42,
              spreadRadius: 1,
            ),
          ],
        ),
        child: image,
      );
    }

    if (_floatCtrl == null) return image;

    return AnimatedBuilder(
      animation: _floatCtrl!,
      builder: (context, child) {
        final t = Curves.easeInOutSine.transform(_floatCtrl!.value);
        final dy = (t - 0.5) * 9.0;
        final rot = (t - 0.5) * 0.08;
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(angle: rot, child: child),
        );
      },
      child: image,
    );
  }
}

/// Tactile One UI spring press wrapper giving crisp scale feedback on tap.
class BouncyTap extends StatefulWidget {
  const BouncyTap({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.94,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;

  @override
  State<BouncyTap> createState() => _BouncyTapState();
}

class _BouncyTapState extends State<BouncyTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Smooth staggered entrance reveal (subtle upward slide + fade).
class OneUiReveal extends StatelessWidget {
  const OneUiReveal({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offsetY = 14,
  });

  final Widget child;
  final int delayMs;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 360 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, c) {
        final adjusted = ((value * (360 + delayMs) - delayMs) / 360.0)
            .clamp(0.0, 1.0);
        return Opacity(
          opacity: adjusted,
          child: Transform.translate(
            offset: Offset(0, (1 - adjusted) * offsetY),
            child: c,
          ),
        );
      },
      child: child,
    );
  }
}

/// Clean SolarIcons wallet badge indicator (Banknote for Cash, Smartphone for Digital).
/// Completely original OneWallet iconography (zero dot-matrix indicators).
class WalletDotGlyph extends StatelessWidget {
  const WalletDotGlyph({
    super.key,
    required this.wallet,
    this.size = 12,
  });

  final WalletSource wallet;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final isCash = wallet == WalletSource.cash;
    final color = isCash ? p.walletCash : p.walletDigital;
    final iconSz = (size + 4.5).clamp(11.0, 20.0);

    return Icon(
      isCash ? SolarIconsBold.banknote2 : SolarIconsBold.smartphone2,
      size: iconSz,
      color: color,
    );
  }
}

/// Clean SolarIcons analytics icon matching the top-bar glass button style.
class StatusDotMatrixGlyph extends StatelessWidget {
  const StatusDotMatrixGlyph({
    super.key,
    this.color = OneWalletColors.walletCash,
    this.size = 18,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    return Icon(
      SolarIconsOutline.pieChart2,
      size: size + 2,
      color: p.textSecondary,
    );
  }
}

/// Sleek OneWallet Split Capsule Progress Bar (Emerald = Cash, Ocean Blue = Digital).
class WalletSegmentedBar extends StatelessWidget {
  const WalletSegmentedBar({
    super.key,
    required this.cashRemaining,
    required this.digitalRemaining,
    required this.totalBudget,
  });

  final int cashRemaining;
  final int digitalRemaining;
  final int totalBudget;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final safeTotal = totalBudget <= 0 ? 1 : totalBudget;
    final cashRatio =
        (cashRemaining.clamp(0, safeTotal) / safeTotal).clamp(0.0, 1.0);
    final digitalRatio =
        (digitalRemaining.clamp(0, safeTotal) / safeTotal).clamp(0.0, 1.0);
    final remainingRatio = (1.0 - cashRatio - digitalRatio).clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: 9,
        width: double.infinity,
        color: p.dotEmpty,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final totalW = constraints.maxWidth;
            final hasBoth = cashRatio > 0.01 && digitalRatio > 0.01;
            const gap = 3.0;
            final usableW = hasBoth ? math.max(0.0, totalW - gap) : totalW;
            final cashW = usableW * cashRatio;
            final digW = usableW * digitalRatio;

            return Row(
              children: [
                if (cashW > 0.5)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    width: cashW,
                    height: 9,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: [
                          p.walletCash,
                          Color.lerp(p.walletCash, Colors.white, 0.16)!,
                        ],
                      ),
                    ),
                  ),
                if (hasBoth) const SizedBox(width: gap),
                if (digW > 0.5)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    width: digW,
                    height: 9,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: [
                          p.walletDigital,
                          Color.lerp(p.walletDigital, Colors.white, 0.16)!,
                        ],
                      ),
                    ),
                  ),
                if (remainingRatio > 0) const Spacer(),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Smooth OneWallet Split Track Slider for Cash vs Digital budget allocation.
class PaymentSplitDotSlider extends StatelessWidget {
  const PaymentSplitDotSlider({
    super.key,
    required this.cashRatio,
    required this.onChanged,
  });

  final double cashRatio;
  final ValueChanged<double> onChanged;

  void _handleTouch(Offset localPos, double width) {
    if (width <= 0) return;
    final raw = (localPos.dx / width).clamp(0.0, 1.0);
    final snapped = (raw * 20).round() / 20.0;
    onChanged(snapped);
  }

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        const thumbSize = 22.0;
        final ratio = cashRatio.clamp(0.0, 1.0);
        final thumbX = (ratio * (w - thumbSize)).clamp(0.0, w - thumbSize);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _handleTouch(d.localPosition, w),
          onHorizontalDragUpdate: (d) => _handleTouch(d.localPosition, w),
          child: SizedBox(
            height: 36,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 10,
                    width: w,
                    child: Row(
                      children: [
                        Container(
                          width: w * ratio,
                          color: p.walletCash,
                        ),
                        Expanded(
                          child: Container(
                            color: p.walletDigital,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: thumbX,
                  child: Container(
                    width: thumbSize,
                    height: thumbSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.isLight ? Colors.white : p.textPrimary,
                      border: Border.all(
                        color: p.isLight ? p.hairline : Colors.black26,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.24),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Soft radial-tinted circular category icon using unified Solar Icons.
class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    super.key,
    required this.iconKey,
    required this.colorHex,
    this.size = 38,
  });

  final String iconKey;
  final int colorHex;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final base = Color(colorHex);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.25, -0.3),
          radius: 0.9,
          colors: [
            base.withValues(alpha: p.isLight ? 0.28 : 0.44),
            base.withValues(alpha: p.isLight ? 0.14 : 0.16),
          ],
        ),
        border: Border.all(
          color: base.withValues(alpha: p.isLight ? 0.34 : 0.28),
          width: 0.8,
        ),
      ),
      child: Icon(
        OneWalletTheme.iconForCategoryKey(iconKey),
        size: size * 0.48,
        color: p.isLight
            ? Color.lerp(base, Colors.black, 0.32)!
            : OneWalletColors.textPrimary.withValues(alpha: 0.95),
      ),
    );
  }
}

/// Floating iPhone-style Liquid Glass 5-Menu Capsule Dock with effortless neutral glass
/// matching the restrained frosted aesthetic of the Settings button in both Dark & Light modes.
class LiquidGlassBottomDock extends StatelessWidget {
  const LiquidGlassBottomDock({
    super.key,
    required this.selectedIndex,
    required this.mood,
    required this.onSelectTab,
    required this.onTapAdd,
    this.onLongPressAdd,
  });

  final int selectedIndex;
  final BookMoodTint mood;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onTapAdd;
  final VoidCallback? onLongPressAdd;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final isLight = p.isLight;

    // Effortless neutral translucent frosted glass (matching the Settings circle button feel!)
    final glassFill = isLight
        ? const Color(0x88F8FAFD)
        : const Color(0x20FFFFFF);
    final glassBase = isLight
        ? const Color(0x120E1726)
        : const Color(0x990D0F14);
    final dockColor = Color.alphaBlend(glassFill, glassBase);
    final borderColor = isLight
        ? const Color(0x1E0E1726)
        : const Color(0x20FFFFFF);

    const dockHeight = 58.0;
    const orbDiameter = 50.0;
    const orbRadius = orbDiameter / 2;
    const cradleGap = 5.5;
    const orbProtrusion = 13.0; // Orb sits deeper so the concave glass cradle dips dramatically
    const orbCenterOffsetY = orbRadius - orbProtrusion; // 12.0px into dock top (42.5px cradle bottom, 15.5px glass bridge below)
    const totalHeight = dockHeight + orbProtrusion;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Compact Telegram-style centered width instead of full-width stretching
            final dockWidth = math.max(
              220.0,
              math.min(306.0, constraints.maxWidth - 40.0),
            );
            const centerCradleSpacer = 82.0;

            return Center(
              child: SizedBox(
                width: dockWidth,
                height: totalHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomCenter,
                  children: [
                    // 1. Soft contoured drop shadow following the concave cradle path
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: dockHeight,
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _CradledDockShadowPainter(
                            orbRadius: orbRadius,
                            cradleGap: cradleGap,
                            orbCenterY: orbCenterOffsetY,
                            shadowColor: Colors.black.withValues(
                              alpha: isLight ? 0.10 : 0.42,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // 2. Sculpted Liquid Glass pill that sweeps smoothly UNDER the '+' orb
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: dockHeight,
                      child: ClipPath(
                        clipper: _CradledDockClipper(
                          orbRadius: orbRadius,
                          cradleGap: cradleGap,
                          orbCenterY: orbCenterOffsetY,
                        ),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                          child: CustomPaint(
                            foregroundPainter: _CradledDockBorderPainter(
                              orbRadius: orbRadius,
                              cradleGap: cradleGap,
                              orbCenterY: orbCenterOffsetY,
                              borderColor: borderColor,
                            ),
                            child: Container(
                              color: dockColor,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _LiquidDockItem(
                                      icon: SolarIconsOutline.home2,
                                      activeIcon: SolarIconsBold.home2,
                                      label: 'Saldo',
                                      selected: selectedIndex == 0,
                                      onTap: () => onSelectTab(0),
                                    ),
                                  ),
                                  Expanded(
                                    child: _LiquidDockItem(
                                      icon: SolarIconsOutline.card,
                                      activeIcon: SolarIconsOutline.card,
                                      label: 'Kartu',
                                      selected: selectedIndex == 1,
                                      onTap: () => onSelectTab(1),
                                    ),
                                  ),
                                  // Open concave valley directly beneath the floating '+' orb
                                  const SizedBox(width: centerCradleSpacer),
                                  Expanded(
                                    child: _LiquidDockItem(
                                      icon: SolarIconsOutline.billList,
                                      activeIcon: SolarIconsBold.billList,
                                      label: 'Riwayat',
                                      selected: selectedIndex == 2,
                                      onTap: () => onSelectTab(2),
                                    ),
                                  ),
                                  Expanded(
                                    child: _LiquidDockItem(
                                      icon: SolarIconsOutline.book2,
                                      activeIcon: SolarIconsBold.book2,
                                      label: 'Buku',
                                      selected: selectedIndex == 3,
                                      onTap: () => onSelectTab(3),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // 3. Elevated floating '+' orb protruding cleanly above the concave cradle
                    // Uses the EXACT same translucent frosted glass language as the dock in both Dark & Light modes!
                    Positioned(
                      top: 0,
                      child: Tooltip(
                        message: 'Catat',
                        child: BouncyTap(
                          onTap: onTapAdd,
                          onLongPress: onLongPressAdd,
                          pressedScale: 0.90,
                          child: Container(
                            width: orbDiameter,
                            height: orbDiameter,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isLight ? 0.11 : 0.40,
                                  ),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: BackdropFilter(
                                filter: ImageFilter.blur(
                                  sigmaX: 28,
                                  sigmaY: 28,
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      center: const Alignment(0.0, -0.45),
                                      radius: 0.92,
                                      colors: isLight
                                          ? [
                                              Color.alphaBlend(
                                                Colors.white
                                                    .withValues(alpha: 0.36),
                                                dockColor,
                                              ),
                                              dockColor,
                                            ]
                                          : [
                                              Color.alphaBlend(
                                                Colors.white
                                                    .withValues(alpha: 0.08),
                                                dockColor,
                                              ),
                                              dockColor,
                                            ],
                                    ),
                                    border: Border.all(
                                      color: borderColor,
                                      width: 1.0,
                                    ),
                                  ),
                                  child: Icon(
                                    SolarIconsOutline.addCircle,
                                    size: 24,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Builds a mathematically C1-continuous stadium capsule path with a smooth
/// concave cradle dipping cleanly underneath the protruding center '+' orb.
Path _buildCradledDockPath(
  Size size, {
  required double orbRadius,
  required double cradleGap,
  required double orbCenterY,
}) {
  final w = size.width;
  final h = size.height;
  final pillR = h / 2;
  final cx = w / 2;

  final rc = orbRadius + cradleGap; // Concave cradle radius
  const rs = 10.0; // Smooth shoulder fillet radius
  final dy = rs - orbCenterY;
  final dist = rc + rs;
  final dx = math.sqrt(math.max(0.0, dist * dist - dy * dy));
  final alpha = math.atan2(-dy, dx); // Slightly negative angle

  final path = Path()
    ..moveTo(pillR, 0)
    ..lineTo(cx - dx, 0)
    // Left smooth shoulder fillet curving down into the concave valley
    ..arcTo(
      Rect.fromCircle(center: Offset(cx - dx, rs), radius: rs),
      -math.pi / 2,
      math.pi / 2 + alpha,
      false,
    )
    // Concave cradle sweeping smoothly UNDER the floating '+' orb
    ..arcTo(
      Rect.fromCircle(center: Offset(cx, orbCenterY), radius: rc),
      math.pi + alpha,
      -(math.pi + 2 * alpha),
      false,
    )
    // Right smooth shoulder fillet curving back up to the flat top edge
    ..arcTo(
      Rect.fromCircle(center: Offset(cx + dx, rs), radius: rs),
      -math.pi - alpha,
      math.pi / 2 + alpha,
      false,
    )
    ..lineTo(w - pillR, 0)
    // Right capsule semicircle
    ..arcTo(
      Rect.fromCircle(center: Offset(w - pillR, pillR), radius: pillR),
      -math.pi / 2,
      math.pi,
      false,
    )
    ..lineTo(pillR, h)
    // Left capsule semicircle
    ..arcTo(
      Rect.fromCircle(center: Offset(pillR, pillR), radius: pillR),
      math.pi / 2,
      math.pi,
      false,
    )
    ..close();

  return path;
}

class _CradledDockClipper extends CustomClipper<Path> {
  const _CradledDockClipper({
    required this.orbRadius,
    required this.cradleGap,
    required this.orbCenterY,
  });

  final double orbRadius;
  final double cradleGap;
  final double orbCenterY;

  @override
  Path getClip(Size size) => _buildCradledDockPath(
        size,
        orbRadius: orbRadius,
        cradleGap: cradleGap,
        orbCenterY: orbCenterY,
      );

  @override
  bool shouldReclip(covariant _CradledDockClipper oldClipper) =>
      oldClipper.orbRadius != orbRadius ||
      oldClipper.cradleGap != cradleGap ||
      oldClipper.orbCenterY != orbCenterY;
}

class _CradledDockShadowPainter extends CustomPainter {
  const _CradledDockShadowPainter({
    required this.orbRadius,
    required this.cradleGap,
    required this.orbCenterY,
    required this.shadowColor,
  });

  final double orbRadius;
  final double cradleGap;
  final double orbCenterY;
  final Color shadowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildCradledDockPath(
      size,
      orbRadius: orbRadius,
      cradleGap: cradleGap,
      orbCenterY: orbCenterY,
    );
    final paint = Paint()
      ..color = shadowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
    canvas.save();
    canvas.translate(0, 7);
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CradledDockShadowPainter oldDelegate) =>
      oldDelegate.shadowColor != shadowColor;
}

class _CradledDockBorderPainter extends CustomPainter {
  const _CradledDockBorderPainter({
    required this.orbRadius,
    required this.cradleGap,
    required this.orbCenterY,
    required this.borderColor,
  });

  final double orbRadius;
  final double cradleGap;
  final double orbCenterY;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildCradledDockPath(
      size,
      orbRadius: orbRadius,
      cradleGap: cradleGap,
      orbCenterY: orbCenterY,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = borderColor;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CradledDockBorderPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor;
}

class _LiquidDockItem extends StatelessWidget {
  const _LiquidDockItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final isLight = p.isLight;
    final activePillBg = isLight
        ? const Color(0x160E1726)
        : const Color(0x1EFFFFFF);

    return Tooltip(
      message: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? activePillBg : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: selected ? 1.08 : 1.0,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    selected ? activeIcon : icon,
                    size: 19,
                    color: selected ? p.textPrimary : p.textSecondary,
                  ),
                ),
                const SizedBox(height: 1.5),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.2,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? p.textPrimary : p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Frosted dark-graphite circular `+` button in the pitch-black bottom dock.
class OrwalAddButton extends StatelessWidget {
  const OrwalAddButton({
    super.key,
    required this.onTap,
    this.onLongPress,
  });

  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Catat',
      child: BouncyTap(
        onTap: onTap,
        onLongPress: onLongPress,
        pressedScale: 0.90,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              center: Alignment(0.0, -0.45),
              radius: 0.88,
              colors: [
                Color(0xFF434852),
                Color(0xFF23262C),
                Color(0xFF15171B),
              ],
            ),
            border: Border.all(
              color: const Color(0x33FFFFFF),
              width: 0.9,
            ),
          ),
          child: const Icon(
            SolarIconsOutline.addCircle,
            size: 26,
            color: Color(0xFFE6E9EF),
          ),
        ),
      ),
    );
  }
}

/// Clean matte surface card with optional subtle Blue Star mascot watermark (auto-adapts to Dark/Light).
class OneUiSurfaceCard extends StatelessWidget {
  const OneUiSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 22,
    this.color,
    this.borderColor,
    this.onTap,
    this.mascotWatermark = false,
    this.mascotSize = 68,
    this.mascotOpacity = 0.09,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final bool mascotWatermark;
  final double mascotSize;
  final double mascotOpacity;

  Color _resolveAdaptiveColor(OneWalletPalette p) {
    final c = color;
    if (c == null) return p.bgSurface;
    if (!p.isLight) return c;
    // Automatically remap legacy dark surface tokens cleanly in Light mode
    if (c == OneWalletColors.bgSurface) return p.bgSurface;
    if (c == OneWalletColors.bgCanvas) return p.bgSurfaceSolid;
    if (c == OneWalletColors.bgSurfaceSolid) return p.bgSurfaceSolid;
    if (c == OneWalletColors.bgSurfaceElevated) return p.bgSurfaceElevated;
    if (c == const Color(0x5C07090D) || c == const Color(0x6607090D)) {
      return p.bgGlassCard;
    }
    return c;
  }

  Color? _resolveAdaptiveBorder(OneWalletPalette p) {
    if (borderColor == null) {
      return p.isLight ? p.hairlineSubtle : null;
    }
    if (!p.isLight) return borderColor;
    if (borderColor == OneWalletColors.hairline) return p.hairline;
    if (borderColor == OneWalletColors.hairlineSubtle) return p.hairlineSubtle;
    return borderColor;
  }

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final resolvedColor = _resolveAdaptiveColor(p);
    final resolvedBorder = _resolveAdaptiveBorder(p);

    Widget inner = Padding(padding: padding, child: child);

    if (mascotWatermark) {
      inner = Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            right: -mascotSize * 0.22,
            bottom: -mascotSize * 0.22,
            child: IgnorePointer(
              child: StarMascot(
                size: mascotSize,
                opacity: p.isLight ? mascotOpacity * 1.35 : mascotOpacity,
                angle: -0.22,
              ),
            ),
          ),
          inner,
        ],
      );
    }

    final body = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        decoration: BoxDecoration(
          color: resolvedColor,
          borderRadius: BorderRadius.circular(borderRadius),
          border: resolvedBorder == null
              ? null
              : Border.all(color: resolvedBorder, width: 0.8),
        ),
        child: inner,
      ),
    );

    if (onTap == null) return body;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(borderRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        splashColor: (p.isLight ? Colors.black : Colors.white)
            .withValues(alpha: 0.06),
        highlightColor: (p.isLight ? Colors.black : Colors.white)
            .withValues(alpha: 0.03),
        child: body,
      ),
    );
  }
}
