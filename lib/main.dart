import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'data/repositories/wallet_repository.dart';
import 'data/services/security_service.dart';
import 'ui/core/theme/one_wallet_theme.dart';
import 'ui/core/widgets/one_wallet_widgets.dart';
import 'ui/features/security/views/pin_lock_screen.dart';
import 'ui/features/shell/view_models/wallet_view_model.dart';
import 'ui/features/shell/views/main_shell_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  runApp(const OneWalletApp());
}

class OneWalletApp extends StatefulWidget {
  const OneWalletApp({super.key});

  @override
  State<OneWalletApp> createState() => _OneWalletAppState();
}

class _OneWalletAppState extends State<OneWalletApp>
    with WidgetsBindingObserver {
  late final SecurityService _securityService;
  late final WalletViewModel _walletViewModel;

  bool _checkingLock = true;
  bool _isLocked = false;
  DateTime? _pausedAt;

  // Draggable web-preview position for the Floating Bubble demo
  Offset _webBubbleOffset = const Offset(346, 170);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _securityService = SecurityService();
    _walletViewModel = WalletViewModel(
      repository: WalletRepository(),
      securityService: _securityService,
    );
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final pinEnabled = await _securityService.isPinEnabled();
    await _walletViewModel.initialize();
    if (!mounted) return;
    setState(() {
      _isLocked = pinEnabled;
      _checkingLock = false;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      _walletViewModel.refreshFloatingBubbleState();
      if (_pausedAt != null &&
          DateTime.now().difference(_pausedAt!).inSeconds >= 8 &&
          _walletViewModel.pinEnabled &&
          !_isLocked) {
        setState(() => _isLocked = true);
      }
      _pausedAt = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _walletViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _walletViewModel,
      builder: (context, _) {
        final isLight = _walletViewModel.isLightMode;
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness:
                isLight ? Brightness.dark : Brightness.light,
            statusBarBrightness: isLight ? Brightness.light : Brightness.dark,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarIconBrightness:
                isLight ? Brightness.dark : Brightness.light,
            systemNavigationBarContrastEnforced: false,
          ),
        );

        return MaterialApp(
          title: 'OneWallet',
          debugShowCheckedModeBanner: false,
          theme: OneWalletTheme.build(isLight: isLight),
          builder: (context, child) {
            final content = child ?? const SizedBox.shrink();
            if (!kIsWeb) return content;

            return LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth > 520;
                if (!isDesktop) {
                  return _withWebFloatingBubble(content, constraints.maxWidth);
                }

                const frameWidth = 412.0;
                final frameHeight =
                    (constraints.maxHeight - 36).clamp(640.0, 880.0);

                return ColoredBox(
                  color: isLight
                      ? const Color(0xFFE5EAF2)
                      : const Color(0xFF04070E),
                  child: Center(
                    child: Container(
                      width: frameWidth,
                      height: frameHeight,
                      decoration: BoxDecoration(
                        color: isLight
                            ? OneWalletPalette.light.bgPitch
                            : OneWalletColors.bgPitch,
                        borderRadius: BorderRadius.circular(36),
                        border: Border.all(
                          color: isLight
                              ? OneWalletPalette.light.hairline
                              : OneWalletColors.hairline,
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isLight ? 0.16 : 0.65,
                            ),
                            blurRadius: 40,
                            offset: const Offset(0, 18),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _withWebFloatingBubble(content, frameWidth),
                    ),
                  ),
                );
              },
            );
          },
          home: _checkingLock
              ? Scaffold(
                  backgroundColor: isLight
                      ? OneWalletPalette.light.bgCanvas
                      : OneWalletColors.bgCanvas,
                  body: const SizedBox.shrink(),
                )
              : _isLocked
                  ? PinLockScreen(
                      mode: PinScreenMode.unlock,
                      onUnlocked: () => setState(() => _isLocked = false),
                    )
                  : MainShellScreen(viewModel: _walletViewModel),
        );
      },
    );
  }

  Widget _withWebFloatingBubble(Widget child, double containerWidth) {
    return ListenableBuilder(
      listenable: _walletViewModel,
      builder: (context, _) {
        if (!_walletViewModel.floatingBubbleEnabled) {
          return child;
        }
        return Stack(
          children: [
            child,
            Positioned(
              left: _webBubbleOffset.dx.clamp(8.0, containerWidth - 66.0),
              top: _webBubbleOffset.dy.clamp(48.0, 760.0),
              child: GestureDetector(
                onPanUpdate: (details) {
                  setState(() {
                    _webBubbleOffset = Offset(
                      (_webBubbleOffset.dx + details.delta.dx)
                          .clamp(8.0, containerWidth - 66.0),
                      (_webBubbleOffset.dy + details.delta.dy)
                          .clamp(48.0, 760.0),
                    );
                  });
                },
                onPanEnd: (_) {
                  setState(() {
                    final snapLeft =
                        _webBubbleOffset.dx + 29 < containerWidth / 2;
                    _webBubbleOffset = Offset(
                      snapLeft ? 10.0 : containerWidth - 68.0,
                      _webBubbleOffset.dy,
                    );
                  });
                },
                onTap: () {
                  if (_isLocked) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 2),
                      content: Text(
                        'Preview Floating Bubble OneWallet (di HP Android melayang di atas semua app).',
                      ),
                    ),
                  );
                },
                child: const SizedBox(
                  width: 54,
                  height: 54,
                  child: Center(
                    child: StarMascot(
                      size: 46,
                      withFocusGlow: true,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
