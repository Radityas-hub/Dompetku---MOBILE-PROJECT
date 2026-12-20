import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'providers/exchange_rate_provider.dart';
import 'providers/wallet_provider.dart';
import 'screens/add_transaction_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/budget_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/floating_bottom_nav.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DompetkuApp());
}

class DompetkuApp extends StatelessWidget {
  const DompetkuApp({
    super.key,
    this.walletProvider,
    this.exchangeRateProvider,
    this.skipSplash = false,
  });

  final WalletProvider? walletProvider;
  final ExchangeRateProvider? exchangeRateProvider;
  final bool skipSplash;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (walletProvider != null)
          ChangeNotifierProvider<WalletProvider>.value(value: walletProvider!)
        else
          ChangeNotifierProvider<WalletProvider>(
            create: (_) => WalletProvider(),
          ),
        if (exchangeRateProvider != null)
          ChangeNotifierProvider<ExchangeRateProvider>.value(
            value: exchangeRateProvider!,
          )
        else
          ChangeNotifierProvider<ExchangeRateProvider>(
            create: (_) => ExchangeRateProvider(),
          ),
      ],
      child: MaterialApp(
        title: 'Dompetku',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.buildTheme(),
        locale: const Locale('id', 'ID'),
        supportedLocales: const [
          Locale('id', 'ID'),
          Locale('en', 'US'),
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: skipSplash ? const MainShellScreen() : const SplashScreen(),
      ),
    );
  }
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;

  void _selectTab(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  void _openAddTransaction() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AddTransactionScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onNavigateTab: _selectTab),
      const HistoryScreen(),
      const BudgetScreen(),
      const AnalyticsScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: FloatingBottomNav(
        currentIndex: _currentIndex,
        onTabSelected: _selectTab,
        onAddPressed: _openAddTransaction,
      ),
    );
  }
}
