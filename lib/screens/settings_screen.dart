import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/currency_converter.dart';
import '../logic/formatters.dart';
import '../providers/exchange_rate_provider.dart';
import '../providers/wallet_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/detected_inbox_sheet.dart';
import '../widgets/export_csv_sheet.dart';
import '../widgets/status_pill.dart';
import 'onboarding_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _convertAmountController =
      TextEditingController(text: '100');

  String _fromCurrency = 'USD';
  String _toCurrency = 'IDR';

  @override
  void dispose() {
    _convertAmountController.dispose();
    super.dispose();
  }

  void _swapCurrencies() {
    setState(() {
      final temp = _fromCurrency;
      _fromCurrency = _toCurrency;
      _toCurrency = temp;
    });
  }

  Future<void> _exportCsv() async {
    await showExportCsvSheet(context);
  }

  Future<void> _simulateNotification() async {
    final wallet = context.read<WalletProvider>();
    final simulated = await wallet.simulateIncomingNotification();
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Notifikasi ${simulated.appName} (${AppFormatters.formatRupiah(simulated.detectedAmount)}) masuk ke antrean.',
          ),
          action: SnackBarAction(
            label: 'Tinjau',
            textColor: AppColors.lime,
            onPressed: () => showDetectedInboxSheet(context),
          ),
        ),
      );
  }

  Future<void> _confirmResetData({required bool clearOnly}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          clearOnly ? 'Kosongkan Data Transaksi?' : 'Muat Ulang Data Demo?',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          clearOnly
              ? 'Seluruh transaksi, anggaran, dan antrean notifikasi akan dikosongkan untuk menguji kondisi kosong.'
              : 'Data aplikasi akan dikembalikan ke contoh awal UAS agar semua fitur mudah didemonstrasikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  clearOnly ? AppColors.melebihiText : AppColors.charcoal,
              foregroundColor: Colors.white,
              minimumSize: const Size(100, 44),
            ),
            child: Text(clearOnly ? 'Kosongkan' : 'Muat Ulang'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final wallet = context.read<WalletProvider>();
    if (clearOnly) {
      await wallet.clearAllTransactionsAndBudgets();
    } else {
      await wallet.resetDemoData();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          clearOnly
              ? 'Data transaksi & anggaran dikosongkan.'
              : 'Data demo berhasil dimuat ulang.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rates = context.watch<ExchangeRateProvider>();
    final wallet = context.watch<WalletProvider>();

    final inputVal = double.tryParse(
          _convertAmountController.text.trim().replaceAll(',', '.'),
        ) ??
        0.0;
    final convertedValue = rates.convertBetween(
      amount: inputVal,
      fromCurrency: _fromCurrency,
      toCurrency: _toCurrency,
    );
    final unitValue = rates.convertBetween(
      amount: 1,
      fromCurrency: _fromCurrency,
      toCurrency: _toCurrency,
    );

    final formattedResult = _toCurrency == 'IDR'
        ? AppFormatters.formatRupiah(convertedValue)
        : AppFormatters.formatForeignAmount(convertedValue, _toCurrency);

    final unitCaption = _toCurrency == 'IDR'
        ? '1 $_fromCurrency = ${AppFormatters.formatRupiah(unitValue)}'
        : '1 $_fromCurrency = ${unitValue.toStringAsFixed(4)} $_toCurrency';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Kembali',
                    child: Material(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.cardBorder),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.of(context).pop(),
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(Icons.chevron_left_rounded, size: 26),
                        ),
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Kurs & Pengaturan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.bentoCard(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Kurs Referensi',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Frankfurter API',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: RateStatusBadge(
                                isOffline: rates.isOffline,
                                lastUpdated: rates.lastUpdated,
                                prefix: null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Semantics(
                              button: true,
                              label: 'Perbarui kurs sekarang',
                              child: Material(
                                color: AppColors.subtleSurface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: const BorderSide(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: rates.isLoading
                                      ? null
                                      : () async {
                                          await rates.refreshRates();
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                rates.isOffline
                                                    ? 'Offline: menggunakan kurs tersimpan (${AppFormatters.formatShortDate(rates.lastUpdated)}).'
                                                    : 'Kurs berhasil diperbarui dari Frankfurter API.',
                                              ),
                                            ),
                                          );
                                        },
                                  child: SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: Center(
                                      child: rates.isLoading
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppColors.charcoal,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.refresh_rounded,
                                              size: 20,
                                              color: AppColors.charcoal,
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        GridView.count(
                          padding: EdgeInsets.zero,
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.75,
                          children: [
                            _CurrencyRateCard(
                              code: 'USD',
                              rateToIdr: rates.rateToIdrFor('USD'),
                              badgeBg: const Color(0xFFE6F5FF),
                              badgeFg: const Color(0xFF0369A1),
                            ),
                            _CurrencyRateCard(
                              code: 'SGD',
                              rateToIdr: rates.rateToIdrFor('SGD'),
                              badgeBg: const Color(0xFFFCEAF7),
                              badgeFg: const Color(0xFF9D174D),
                            ),
                            _CurrencyRateCard(
                              code: 'EUR',
                              rateToIdr: rates.rateToIdrFor('EUR'),
                              badgeBg: const Color(0xFFFEF0E4),
                              badgeFg: const Color(0xFF9A3412),
                            ),
                            _CurrencyRateCard(
                              code: 'JPY',
                              rateToIdr: rates.rateToIdrFor('JPY'),
                              badgeBg: AppColors.limeSoft,
                              badgeFg: AppColors.amanText,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.bentoCard(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Konversi Mata Uang',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.subtleSurface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: AppColors.cardBorder),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Expanded(
                                          child: Text(
                                            'Jumlah',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            value: _fromCurrency,
                                            isDense: true,
                                            iconSize: 16,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textPrimary,
                                            ),
                                            items: CurrencyConverter
                                                .supportedCurrencies
                                                .map(
                                                  (code) => DropdownMenuItem(
                                                    value: code,
                                                    child: Text(code),
                                                  ),
                                                )
                                                .toList(),
                                            onChanged: (value) {
                                              if (value == null) return;
                                              setState(() => _fromCurrency = value);
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    TextField(
                                      controller: _convertAmountController,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      onChanged: (_) => setState(() {}),
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                      decoration: const InputDecoration(
                                        hintText: '0',
                                        isDense: true,
                                        filled: false,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Semantics(
                                button: true,
                                label: 'Tukar mata uang konversi',
                                child: Material(
                                  color: AppColors.lime,
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: _swapCurrencies,
                                    child: const SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: Icon(
                                        Icons.swap_horiz_rounded,
                                        color: AppColors.charcoal,
                                        size: 22,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.limeSoft,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Expanded(
                                          child: Text(
                                            'Hasil',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.amanText,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            value: _toCurrency,
                                            isDense: true,
                                            iconSize: 16,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.amanText,
                                            ),
                                            items: CurrencyConverter
                                                .supportedCurrencies
                                                .map(
                                                  (code) => DropdownMenuItem(
                                                    value: code,
                                                    child: Text(code),
                                                  ),
                                                )
                                                .toList(),
                                            onChanged: (value) {
                                              if (value == null) return;
                                              setState(() => _toCurrency = value);
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        formattedResult,
                                        style: const TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          unitCaption,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Deteksi Otomatis (Android)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.bentoCard(),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Baca Notifikasi Pembayaran',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'BCA, BRI, GoPay, DANA, Jago',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: wallet.notificationListenerEnabled,
                              activeThumbColor: Colors.white,
                              activeTrackColor: AppColors.lime,
                              onChanged: (value) async {
                                final msg = await wallet
                                    .toggleNotificationListener(value);
                                if (!context.mounted) return;
                                if (msg != null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(msg)),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: _simulateNotification,
                            child: const Text('Simulasi Notifikasi Masuk'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Data',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: AppTheme.bentoCard(),
                    child: Column(
                      children: [
                        _SettingsActionRow(
                          icon: Icons.download_rounded,
                          label: 'Ekspor Transaksi ke CSV',
                          onTap: _exportCsv,
                        ),
                        const Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: AppColors.cardBorder,
                        ),
                        _SettingsActionRow(
                          icon: Icons.play_circle_outline_rounded,
                          label: 'Putar Ulang Onboarding',
                          onTap: () {
                            Navigator.of(context).push(
                              PageRouteBuilder<void>(
                                transitionDuration:
                                    const Duration(milliseconds: 340),
                                pageBuilder: (_, _, _) =>
                                    const OnboardingScreen(isReplay: true),
                                transitionsBuilder: (_, anim, _, child) =>
                                    FadeTransition(opacity: anim, child: child),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _confirmResetData(clearOnly: false),
                          icon: const Icon(Icons.restart_alt_rounded, size: 18),
                          label: const Text('Reset Demo'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _confirmResetData(clearOnly: true),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.melebihiText,
                            side: BorderSide(
                              color:
                                  AppColors.melebihiBar.withValues(alpha: 0.4),
                            ),
                          ),
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 18,
                          ),
                          label: const Text('Kosongkan'),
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
    );
  }
}

class _CurrencyRateCard extends StatelessWidget {
  const _CurrencyRateCard({
    required this.code,
    required this.rateToIdr,
    required this.badgeBg,
    required this.badgeFg,
  });

  final String code;
  final double rateToIdr;
  final Color badgeBg;
  final Color badgeFg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.subtleSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              code,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: badgeFg,
              ),
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppFormatters.formatRupiah(rateToIdr),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsActionRow extends StatelessWidget {
  const _SettingsActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.subtleSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: AppColors.textPrimary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
