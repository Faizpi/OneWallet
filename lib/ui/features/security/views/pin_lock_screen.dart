import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../../data/services/security_service.dart';
import '../../../core/theme/one_wallet_theme.dart';
import '../../../core/widgets/one_wallet_widgets.dart';

enum PinScreenMode {
  unlock,
  setup,
  verifyToDisable,
}

class PinLockScreen extends StatefulWidget {
  const PinLockScreen({
    super.key,
    required this.mode,
    this.onUnlocked,
  });

  final PinScreenMode mode;
  final VoidCallback? onUnlocked;

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  static const int _pinLength = 4;
  final SecurityService _security = SecurityService();

  String _input = '';
  String? _firstSetupPin;
  String? _errorText;
  bool _busy = false;

  String get _headline {
    switch (widget.mode) {
      case PinScreenMode.unlock:
        return 'Masukkan PIN';
      case PinScreenMode.setup:
        return _firstSetupPin == null ? 'Buat PIN' : 'Konfirmasi PIN';
      case PinScreenMode.verifyToDisable:
        return 'Verifikasi PIN';
    }
  }

  Future<void> _onDigitTap(String digit) async {
    if (_busy || _input.length >= _pinLength) return;
    HapticFeedback.lightImpact();
    setState(() {
      _errorText = null;
      _input += digit;
    });

    if (_input.length == _pinLength) {
      await _handleCompletedPin(_input);
    }
  }

  void _onBackspace() {
    if (_busy || _input.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _errorText = null;
      _input = _input.substring(0, _input.length - 1);
    });
  }

  Future<void> _handleCompletedPin(String pin) async {
    setState(() => _busy = true);
    try {
      switch (widget.mode) {
        case PinScreenMode.unlock:
          final ok = await _security.verifyPin(pin);
          if (!mounted) return;
          if (ok) {
            widget.onUnlocked?.call();
          } else {
            HapticFeedback.heavyImpact();
            setState(() {
              _errorText = 'PIN salah';
              _input = '';
            });
          }
          break;

        case PinScreenMode.setup:
          if (_firstSetupPin == null) {
            setState(() {
              _firstSetupPin = pin;
              _input = '';
            });
          } else if (_firstSetupPin == pin) {
            await _security.setPin(pin);
            if (!mounted) return;
            Navigator.of(context).pop(true);
          } else {
            HapticFeedback.heavyImpact();
            setState(() {
              _errorText = 'PIN tidak cocok';
              _firstSetupPin = null;
              _input = '';
            });
          }
          break;

        case PinScreenMode.verifyToDisable:
          final ok = await _security.verifyPin(pin);
          if (!mounted) return;
          if (ok) {
            Navigator.of(context).pop(true);
          } else {
            HapticFeedback.heavyImpact();
            setState(() {
              _errorText = 'PIN salah';
              _input = '';
            });
          }
          break;
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    final canDismiss = widget.mode != PinScreenMode.unlock;

    return Scaffold(
      backgroundColor: p.bgCanvas,
      body: DiagonalAmbientCanvas(
        intensity: 0.72,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
            child: Column(
              children: [
                Row(
                  children: [
                    if (canDismiss)
                      Material(
                        color: p.iconCircleBg,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(false),
                          customBorder: const CircleBorder(),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              SolarIconsOutline.closeCircle,
                              size: 20,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      )
                    else
                      const SizedBox(height: 44),
                  ],
                ),

                const Spacer(),

                const StarMascot(
                  size: 72,
                  withFocusGlow: true,
                  animateFloat: true,
                ),
                const SizedBox(height: 18),
                Text(
                  _headline,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_pinLength, (i) {
                    final filled = i < _input.length;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: filled ? 15 : 13,
                      height: filled ? 15 : 13,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled ? p.textPrimary : p.bgSurfaceElevated,
                        border: _errorText != null
                            ? Border.all(
                                color: OneWalletColors.statusError,
                                width: 1.5,
                              )
                            : null,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 22,
                  child: _errorText != null
                      ? Text(
                          _errorText!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: OneWalletColors.statusError,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),

                const Spacer(),

                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: Column(
                    children: [
                      _keypadRow(['1', '2', '3']),
                      const SizedBox(height: 12),
                      _keypadRow(['4', '5', '6']),
                      const SizedBox(height: 12),
                      _keypadRow(['7', '8', '9']),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const SizedBox(width: 76, height: 62),
                          _DigitKey(
                            label: '0',
                            onTap: () => _onDigitTap('0'),
                          ),
                          SizedBox(
                            width: 76,
                            height: 62,
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              child: InkWell(
                                onTap: _onBackspace,
                                borderRadius: BorderRadius.circular(20),
                                child: Icon(
                                  SolarIconsOutline.backspace,
                                  size: 22,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _keypadRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: digits
          .map((d) => _DigitKey(label: d, onTap: () => _onDigitTap(d)))
          .toList(),
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = OneWalletPalette.of(context);
    return SizedBox(
      width: 76,
      height: 62,
      child: Material(
        color: p.bgSurface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: (p.isLight ? Colors.black : Colors.white)
              .withValues(alpha: 0.08),
          child: Center(
            child: Text(
              label,
              style: OneWalletTheme.tabularStyle(
                TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
