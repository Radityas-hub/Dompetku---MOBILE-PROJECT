import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../logic/budget_calculator.dart';
import '../logic/formatters.dart';
import '../main.dart';
import '../providers/exchange_rate_provider.dart';
import '../providers/wallet_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/status_pill.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.isReplay = false,
  });

  final bool isReplay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  static const int _totalPages = 4;

  late final PageController _pageController;
  late final TextEditingController _nameController;

  late final AnimationController _orbitController;
  late final AnimationController _notifController;
  late final AnimationController _budgetController;
  late final AnimationController _floatController;

  double _pageOffset = 0.0;
  int _currentPage = 0;

  String _selectedOrbitCurrency = 'USD';
  double _budgetStartRatio = 0.60;
  double _budgetTargetRatio = 0.92;
  bool _isFinishing = false;

  @override
  void initState() {
    super.initState();
    final initialName = context.read<WalletProvider>().userDisplayName;
    _nameController = TextEditingController(text: initialName);

    _pageController = PageController()..addListener(_onPageScroll);

    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();

    _notifController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );

    _budgetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  void _onPageScroll() {
    if (!_pageController.hasClients) return;
    final page = _pageController.page ?? 0.0;
    if ((page - _pageOffset).abs() > 0.001) {
      setState(() => _pageOffset = page);
    }
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
    HapticFeedback.selectionClick();

    if (index == 1) {
      _notifController.forward(from: 0);
    } else if (index == 2) {
      _playBudgetDemo(from: 0.60, to: 0.92);
    }
  }

  void _playBudgetDemo({required double from, required double to}) {
    setState(() {
      _budgetStartRatio = from;
      _budgetTargetRatio = to;
    });
    _budgetController.forward(from: 0);
  }

  Future<void> _handlePrevious() async {
    if (_currentPage <= 0 || _isFinishing) return;
    HapticFeedback.lightImpact();
    await _pageController.previousPage(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _handleNextOrFinish() async {
    if (_isFinishing) return;
    HapticFeedback.lightImpact();

    if (_currentPage < _totalPages - 1) {
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    await _finishOnboarding(saveEnteredName: true);
  }

  Future<void> _handleSkip() async {
    if (_isFinishing) return;
    HapticFeedback.lightImpact();
    await _finishOnboarding(saveEnteredName: false);
  }

  Future<void> _finishOnboarding({required bool saveEnteredName}) async {
    _isFinishing = true;
    final wallet = context.read<WalletProvider>();
    final enteredName = saveEnteredName ? _nameController.text.trim() : null;
    await wallet.completeOnboarding(
      displayName: (enteredName != null && enteredName.isNotEmpty)
          ? enteredName
          : (saveEnteredName ? WalletProvider.defaultDisplayName : null),
    );

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => const MainShellScreen(),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
      (route) => false,
    );
  }

  Future<void> _requestNotificationPermission() async {
    HapticFeedback.lightImpact();
    final wallet = context.read<WalletProvider>();
    final message = await wallet.toggleNotificationListener(true);
    if (!mounted) return;
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  void dispose() {
    _pageController.removeListener(_onPageScroll);
    _pageController.dispose();
    _nameController.dispose();
    _orbitController.dispose();
    _notifController.dispose();
    _budgetController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();
    final rates = context.watch<ExchangeRateProvider>();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isLastPage = _currentPage == _totalPages - 1;
    final glowAlignmentX = ((_pageOffset / (_totalPages - 1)) - 0.5) * 0.45;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned(
            top: -110,
            left: -80,
            right: -80,
            height: 360,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(glowAlignmentX, -0.55),
                    radius: 0.92,
                    colors: [
                      AppColors.lime.withValues(alpha: 0.24),
                      AppColors.lime.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Row(
                    children: [
                      IgnorePointer(
                        ignoring: _currentPage == 0,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 200),
                          opacity: _currentPage == 0 ? 0.0 : 1.0,
                          child: IconButton(
                            tooltip: 'Slide sebelumnya',
                            onPressed: _handlePrevious,
                            style: IconButton.styleFrom(
                              minimumSize: const Size(44, 44),
                              foregroundColor: AppColors.textPrimary,
                            ),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      IgnorePointer(
                        ignoring: isLastPage,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 200),
                          opacity: isLastPage ? 0.0 : 1.0,
                          child: TextButton(
                            onPressed: _handleSkip,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              minimumSize: const Size(64, 44),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            child: const Text(
                              'Lewati',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    children: [
                      _OrbitCurrencySlide(
                        orbitController: _orbitController,
                        pageDelta: _pageOffset - 0,
                        selectedCurrency: _selectedOrbitCurrency,
                        rateToIdr: rates.rateToIdrFor(_selectedOrbitCurrency),
                        reduceMotion: reduceMotion,
                        onSelectCurrency: (code) {
                          HapticFeedback.lightImpact();
                          setState(() => _selectedOrbitCurrency = code);
                        },
                      ),
                      _NotificationMockupSlide(
                        notifController: _notifController,
                        pageDelta: _pageOffset - 1,
                        isEnabled: wallet.notificationListenerEnabled,
                        onEnableTap: _requestNotificationPermission,
                        onLaterTap: () {
                          HapticFeedback.lightImpact();
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutCubic,
                          );
                        },
                      ),
                      _BudgetDemoSlide(
                        budgetController: _budgetController,
                        startRatio: _budgetStartRatio,
                        targetRatio: _budgetTargetRatio,
                        pageDelta: _pageOffset - 2,
                        onReplayTap: () {
                          HapticFeedback.lightImpact();
                          _playBudgetDemo(from: 0.60, to: 0.92);
                        },
                        onSelectPreview: (target) {
                          HapticFeedback.lightImpact();
                          final currentValue = _budgetStartRatio +
                              (_budgetTargetRatio - _budgetStartRatio) *
                                  _budgetController.value;
                          _playBudgetDemo(from: currentValue, to: target);
                        },
                      ),
                      _NamePersonalizationSlide(
                        floatController: _floatController,
                        nameController: _nameController,
                        reduceMotion: reduceMotion,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _handleNextOrFinish(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 6, 24, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _StepProgressDots(
                        total: _totalPages,
                        current: _currentPage,
                      ),
                      const SizedBox(height: 18),
                      _OnboardingPillCta(
                        isLastPage: isLastPage,
                        onTap: _handleNextOrFinish,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepProgressDots extends StatelessWidget {
  const _StepProgressDots({
    required this.total,
    required this.current,
  });

  final int total;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == current ? 22 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == current
                  ? AppColors.charcoal
                  : AppColors.charcoal.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
      ],
    );
  }
}

class _SlideCopyBlock extends StatelessWidget {
  const _SlideCopyBlock({
    required this.badge,
    required this.title,
    required this.description,
  });

  final String badge;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.limeSoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            badge,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.amanText,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
            height: 1.18,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _OnboardingPillCta extends StatelessWidget {
  const _OnboardingPillCta({
    required this.isLastPage,
    required this.onTap,
  });

  final bool isLastPage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = isLastPage ? AppColors.lime : AppColors.charcoal;
    final labelColor = isLastPage ? AppColors.charcoal : Colors.white;
    final iconColor = isLastPage ? AppColors.charcoal : AppColors.lime;

    return Semantics(
      button: true,
      label: isLastPage ? 'Mulai Sekarang' : 'Lanjut ke slide berikutnya',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        height: 54,
        width: double.infinity,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Row(
                  key: ValueKey(isLastPage),
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        isLastPage ? 'Mulai Sekarang' : 'Lanjut',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight:
                              isLastPage ? FontWeight.w800 : FontWeight.w700,
                          color: labelColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 19,
                      color: iconColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbitCurrencySlide extends StatelessWidget {
  const _OrbitCurrencySlide({
    required this.orbitController,
    required this.pageDelta,
    required this.selectedCurrency,
    required this.rateToIdr,
    required this.reduceMotion,
    required this.onSelectCurrency,
  });

  final AnimationController orbitController;
  final double pageDelta;
  final String selectedCurrency;
  final double rateToIdr;
  final bool reduceMotion;
  final ValueChanged<String> onSelectCurrency;

  static const List<_OrbitCurrencySpec> _currencies = [
    _OrbitCurrencySpec('USD', Color(0xFFE6F5FF), Color(0xFF0369A1), -0.65),
    _OrbitCurrencySpec('SGD', Color(0xFFFCEAF7), Color(0xFF9D174D), 0.92),
    _OrbitCurrencySpec('EUR', Color(0xFFFEF0E4), Color(0xFF9A3412), 2.48),
    _OrbitCurrencySpec('JPY', Color(0xFFEEFBD1), Color(0xFF3F6212), 4.05),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stageWidth = math.min(constraints.maxWidth - 32, 320.0);
        final rx = stageWidth * 0.34;
        const ry = 82.0;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: stageWidth,
                  height: 246,
                  child: AnimatedBuilder(
                    animation: orbitController,
                    builder: (context, _) {
                      final spin =
                          reduceMotion ? 0.0 : orbitController.value * math.pi * 2;
                      final centerX = stageWidth / 2;
                      const centerY = 123.0;

                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: Size(stageWidth, 246),
                            painter: _OrbitTrackPainter(rx: rx, ry: ry),
                          ),
                          Container(
                            width: 126,
                            height: 126,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  AppColors.lime.withValues(alpha: 0.34),
                                  AppColors.lime.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                          Transform.translate(
                            offset: Offset(pageDelta * -14, 0),
                            child: Container(
                              width: 82,
                              height: 82,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: AppColors.lime,
                                  width: 2.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        AppColors.charcoal.withValues(alpha: 0.06),
                                    blurRadius: 18,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Rp',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      height: 1.0,
                                      color: AppColors.charcoal,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'IDR',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.amanText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          for (final spec in _currencies)
                            _buildOrbitChip(
                              spec: spec,
                              angle: spec.initialAngle + spin,
                              centerX: centerX,
                              centerY: centerY,
                              rx: rx,
                              ry: ry,
                            ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.94, end: 1.0).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Container(
                    key: ValueKey(selectedCurrency),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.swap_horiz_rounded,
                          size: 16,
                          color: AppColors.amanText,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '1 $selectedCurrency ≈ ${AppFormatters.formatRupiah(rateToIdr)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const _SlideCopyBlock(
                  badge: 'Multi Mata Uang',
                  title: 'Catat Asing, Otomatis Rupiah',
                  description:
                      'Konversi langsung dari API kurs dan tetap jalan meski tanpa internet.',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOrbitChip({
    required _OrbitCurrencySpec spec,
    required double angle,
    required double centerX,
    required double centerY,
    required double rx,
    required double ry,
  }) {
    final selected = spec.code == selectedCurrency;
    final dx = math.cos(angle) * rx + (pageDelta * -26);
    final dy = math.sin(angle) * ry;
    const chipWidth = 68.0;
    const chipHeight = 44.0;

    return Positioned(
      left: centerX + dx - (chipWidth / 2),
      top: centerY + dy - (chipHeight / 2),
      child: AnimatedScale(
        scale: selected ? 1.14 : 1.0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        child: Material(
          color: selected ? AppColors.lime : AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: selected ? AppColors.charcoal : AppColors.cardBorder,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          elevation: selected ? 2 : 0,
          shadowColor: AppColors.charcoal.withValues(alpha: 0.14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onSelectCurrency(spec.code),
            child: SizedBox(
              width: chipWidth,
              height: chipHeight,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: selected ? AppColors.charcoal : spec.foreground,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      spec.code,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: selected ? AppColors.charcoal : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbitCurrencySpec {
  final String code;
  final Color background;
  final Color foreground;
  final double initialAngle;

  const _OrbitCurrencySpec(
    this.code,
    this.background,
    this.foreground,
    this.initialAngle,
  );
}

class _OrbitTrackPainter extends CustomPainter {
  const _OrbitTrackPainter({required this.rx, required this.ry});

  final double rx;
  final double ry;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerPaint = Paint()
      ..color = const Color(0xFFE1E5EC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawOval(
      Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
      outerPaint,
    );

    final innerPaint = Paint()
      ..color = const Color(0xFFECEEF2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawOval(
      Rect.fromCenter(center: center, width: rx * 1.32, height: ry * 1.32),
      innerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitTrackPainter oldDelegate) =>
      oldDelegate.rx != rx || oldDelegate.ry != ry;
}

class _NotificationMockupSlide extends StatelessWidget {
  const _NotificationMockupSlide({
    required this.notifController,
    required this.pageDelta,
    required this.isEnabled,
    required this.onEnableTap,
    required this.onLaterTap,
  });

  final AnimationController notifController;
  final double pageDelta;
  final bool isEnabled;
  final VoidCallback onEnableTap;
  final VoidCallback onLaterTap;

  @override
  Widget build(BuildContext context) {
    final card1Anim = CurvedAnimation(
      parent: notifController,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
    );
    final card2Anim = CurvedAnimation(
      parent: notifController,
      curve: const Interval(0.25, 0.92, curve: Curves.easeOutCubic),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 300,
                  height: 224,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    clipBehavior: Clip.none,
                    children: [
                      Transform.translate(
                        offset: Offset(pageDelta * -14, 0),
                        child: Container(
                          width: 220,
                          height: 212,
                          padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                          decoration: BoxDecoration(
                            color: AppColors.charcoal,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(34),
                              bottom: Radius.circular(22),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.charcoal.withValues(alpha: 0.08),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AppColors.limeSoft,
                                  AppColors.background,
                                ],
                              ),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(25),
                                bottom: Radius.circular(14),
                              ),
                            ),
                            child: Column(
                              children: [
                                const SizedBox(height: 10),
                                Container(
                                  width: 62,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: AppColors.charcoal,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  '09:41',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                    color: AppColors.charcoal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 76,
                        left: 6,
                        right: 6,
                        child: AnimatedBuilder(
                          animation: card1Anim,
                          builder: (context, child) {
                            final t = notifController.isDismissed ? 1.0 : card1Anim.value;
                            return Opacity(
                              opacity: t,
                              child: Transform.translate(
                                offset: Offset(
                                  (pageDelta * -32) + ((1 - t) * 18),
                                  (1 - t) * 14,
                                ),
                                child: child,
                              ),
                            );
                          },
                          child: const _FloatingNotifCard(
                            icon: Icons.qr_code_2_rounded,
                            iconBg: AppColors.infoBg,
                            iconColor: AppColors.infoText,
                            title: 'QRIS · BRImo',
                            subtitle: 'Warung Makan · Baru saja',
                            amount: '-Rp35.000',
                          ),
                        ),
                      ),
                      Positioned(
                        top: 148,
                        left: 16,
                        right: 16,
                        child: AnimatedBuilder(
                          animation: card2Anim,
                          builder: (context, child) {
                            final t = notifController.isDismissed ? 1.0 : card2Anim.value;
                            return Opacity(
                              opacity: t,
                              child: Transform.translate(
                                offset: Offset(
                                  (pageDelta * -52) + ((1 - t) * -18),
                                  (1 - t) * 14,
                                ),
                                child: child,
                              ),
                            );
                          },
                          child: const _FloatingNotifCard(
                            icon: Icons.account_balance_wallet_outlined,
                            iconBg: AppColors.limeSoft,
                            iconColor: AppColors.amanText,
                            title: 'GoPay',
                            subtitle: 'GoRide Kampus · 2m lalu',
                            amount: '-Rp18.000',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: isEnabled
                      ? Container(
                          key: const ValueKey('notif_active'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.limeSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.amanBar.withValues(alpha: 0.45),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 17,
                                color: AppColors.amanText,
                              ),
                              SizedBox(width: 7),
                              Text(
                                'Deteksi Aktif',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.amanText,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          key: const ValueKey('notif_prompt'),
                          children: [
                            ElevatedButton.icon(
                              onPressed: onEnableTap,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.lime,
                                foregroundColor: AppColors.charcoal,
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(
                                Icons.notifications_active_outlined,
                                size: 18,
                              ),
                              label: const Text(
                                'Aktifkan Deteksi Notifikasi',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: onLaterTap,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.textSecondary,
                                minimumSize: const Size(88, 40),
                              ),
                              child: const Text(
                                'Nanti saja',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 14),
                const _SlideCopyBlock(
                  badge: 'Otomatis & Cepat',
                  title: 'Catat dari Notif & Struk',
                  description:
                      'Tinjau transaksi e-wallet atau foto struk belanja tanpa mengetik ulang.',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FloatingNotifCard extends StatelessWidget {
  const _FloatingNotifCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetDemoSlide extends StatelessWidget {
  const _BudgetDemoSlide({
    required this.budgetController,
    required this.startRatio,
    required this.targetRatio,
    required this.pageDelta,
    required this.onReplayTap,
    required this.onSelectPreview,
  });

  final AnimationController budgetController;
  final double startRatio;
  final double targetRatio;
  final double pageDelta;
  final VoidCallback onReplayTap;
  final ValueChanged<double> onSelectPreview;

  Color _interpolatedBarColor(double ratio) {
    if (ratio >= melebihiThreshold) {
      return AppColors.melebihiBar;
    }
    if (ratio >= hampirHabisThreshold) {
      final t = ((ratio - hampirHabisThreshold) / 0.06).clamp(0.0, 1.0);
      return Color.lerp(AppColors.amanBar, AppColors.hampirBar, t)!;
    }
    return AppColors.amanBar;
  }

  @override
  Widget build(BuildContext context) {
    const budgetLimit = 1000000.0;
    final curved = CurvedAnimation(
      parent: budgetController,
      curve: Curves.easeInOutCubic,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: curved,
                  builder: (context, _) {
                    final progress = budgetController.isDismissed
                        ? targetRatio
                        : startRatio + (targetRatio - startRatio) * curved.value;
                    final spent = budgetLimit * progress;
                    final status = BudgetCalculator.calculateBudgetStatus(
                          spent: spent,
                          budgetLimit: budgetLimit,
                        ) ??
                        BudgetStatus.aman;
                    final barColor = _interpolatedBarColor(progress);
                    final percentText = '${(progress * 100).round()}%';

                    return Transform.translate(
                      offset: Offset(pageDelta * -22, 0),
                      child: Material(
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                          side: const BorderSide(color: AppColors.cardBorder),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: onReplayTap,
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: AppColors.softTint(
                                          AppColors.pastelPeach,
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(
                                        Icons.ramen_dining_outlined,
                                        size: 22,
                                        color: AppColors.iconOnPastel(
                                          AppColors.pastelPeach,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Makan & Minum',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${AppFormatters.formatRupiah(spent)} / Rp1.000.000',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 240),
                                      transitionBuilder: (child, anim) =>
                                          FadeTransition(
                                        opacity: anim,
                                        child: ScaleTransition(
                                          scale: Tween<double>(
                                            begin: 0.90,
                                            end: 1.0,
                                          ).animate(anim),
                                          child: child,
                                        ),
                                      ),
                                      child: KeyedSubtree(
                                        key: ValueKey(status),
                                        child: StatusPill(status: status),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(999),
                                        child: LinearProgressIndicator(
                                          value: progress.clamp(0.0, 1.0),
                                          minHeight: 10,
                                          backgroundColor:
                                              const Color(0xFFECEEF2),
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                            barColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    SizedBox(
                                      width: 44,
                                      child: Text(
                                        percentText,
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: StatusPill.foregroundFor(status),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.touch_app_outlined,
                                      size: 14,
                                      color: AppColors.textSecondary,
                                    ),
                                    SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        'Tap kartu untuk ulang simulasi',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _PreviewStateChip(
                      label: 'Aman',
                      selected: targetRatio < hampirHabisThreshold,
                      onTap: () => onSelectPreview(0.60),
                    ),
                    _PreviewStateChip(
                      label: 'Hampir Habis',
                      selected: targetRatio >= hampirHabisThreshold &&
                          targetRatio < melebihiThreshold,
                      onTap: () => onSelectPreview(0.92),
                    ),
                    _PreviewStateChip(
                      label: 'Melebihi',
                      selected: targetRatio >= melebihiThreshold,
                      onTap: () => onSelectPreview(1.06),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const _SlideCopyBlock(
                  badge: 'Anggaran Pintar',
                  title: 'Tahu Batas Sebelum Jebol',
                  description:
                      'Pantau status Aman, Hampir Habis, Melebihi, dan jatah harianmu.',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PreviewStateChip extends StatelessWidget {
  const _PreviewStateChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.charcoal : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected ? AppColors.charcoal : AppColors.cardBorder,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _NamePersonalizationSlide extends StatelessWidget {
  const _NamePersonalizationSlide({
    required this.floatController,
    required this.nameController,
    required this.reduceMotion,
    required this.onChanged,
    required this.onSubmitted,
  });

  final AnimationController floatController;
  final TextEditingController nameController;
  final bool reduceMotion;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final liveName = nameController.text.trim().isEmpty
        ? WalletProvider.defaultDisplayName
        : nameController.text.trim();

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: AppTheme.bentoCard(radius: 24),
                  child: Column(
                    children: [
                      AnimatedBuilder(
                        animation: floatController,
                        builder: (context, child) {
                          final dy = reduceMotion
                              ? 0.0
                              : (floatController.value - 0.5) * 9.0;
                          return Transform.translate(
                            offset: Offset(0, dy),
                            child: child,
                          );
                        },
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.lime,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_rounded,
                            size: 30,
                            color: AppColors.charcoal,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 160),
                        child: Text(
                          'Halo, $liveName',
                          key: ValueKey(liveName),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Pratinjau sapaan di Beranda',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Semantics(
                        textField: true,
                        label: 'Nama panggilan',
                        child: TextField(
                          controller: nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          onChanged: onChanged,
                          onSubmitted: onSubmitted,
                          decoration: InputDecoration(
                            hintText: 'Sutha',
                            prefixIcon: const Icon(
                              Icons.person_outline_rounded,
                              color: AppColors.textSecondary,
                            ),
                            suffixIcon: nameController.text.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Hapus nama',
                                    onPressed: () {
                                      nameController.clear();
                                      onChanged('');
                                    },
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const _SlideCopyBlock(
                  badge: 'Hampir Selesai',
                  title: 'Mau Dipanggil Siapa?',
                  description:
                      'Nama ini akan muncul pada sapaan di Beranda aplikasimu.',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
