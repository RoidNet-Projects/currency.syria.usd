import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../../../core/widgets/double_back_to_close.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/home_provider.dart';
import '../../domain/models/currency.dart';
import '../../domain/models/gold.dart';
import 'package:go_router/go_router.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/widgets/banner_ad_widget.dart';
import '../../../../core/widgets/native_ad_widget.dart';
import '../../../../core/providers/connection_provider.dart';
import '../../../../core/services/ads_service.dart';
import '../../domain/models/currency_utils.dart';

import '../../../../core/widgets/syrian_flag_widget.dart';
import '../../../../core/widgets/gold_ingot_widget.dart';
import '../../../../core/services/notification_service.dart';

String formatPrice(double price, bool isNewCurrency) {
  if (price % 1 == 0) {
    return NumberFormat('#,##0').format(price);
  } else {
    final formatted = NumberFormat('#,##0.00').format(price);
    return formatted.replaceAll(RegExp(r'\.00$'), '');
  }
}

String formatInput(String input) {
  if (input.isEmpty) return '0';
  final parts = input.split('.');
  final intPart = double.tryParse(parts[0]) ?? 0.0;
  final formattedInt = NumberFormat('#,##0').format(intPart);
  if (parts.length > 1) {
    return '$formattedInt.${parts[1]}';
  }
  return formattedInt;
}

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> with SingleTickerProviderStateMixin {
  TabController? _tabController;
  int _currentLength = 5;
  bool _notifInitiated = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeStateProvider);
    final isNewCurrency = ref.watch(newCurrencyModeProvider);
    final loc = AppLocalizations.of(context)!;

    // After the first successful price load (the user has received value),
    // refresh the 7-day notification queue and — once — show the soft ask.
    homeState.maybeWhen(
      data: (_) {
        if (!_notifInitiated) {
          _notifInitiated = true;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            await NotificationService.instance.rescheduleIfNeeded(loc);
            await Future.delayed(const Duration(milliseconds: 2500));
            if (context.mounted) {
              await NotificationService.instance.maybeShowSoftAsk(context);
            }
          });
        }
      },
      orElse: () {},
    );

    final hasHassakah = homeState.maybeWhen(
      data: (snapshot) => snapshot.currencies.any((c) => c.hassakah.buy > 0),
      orElse: () => true,
    );
    final expectedLength = hasHassakah ? 3 : 2;

    if (_tabController == null || _currentLength != expectedLength) {
      _tabController?.dispose();
      _currentLength = expectedLength;
      _tabController = TabController(length: _currentLength, vsync: this, initialIndex: 0);
      _tabController!.addListener(() {
        if (_tabController!.indexIsChanging) return;
        // Interstitial on tab change is allowed but frequency-capped inside
        // AdsService (2-minute cooldown) to stay AdMob-policy compliant.
        AdsService().showInterstitialAd();
      });
    }

    // Use the shortened localized label to save space
    final toggleLabel = Localizations.localeOf(context).languageCode == 'ar' ? 'عملة جديدة' : 'New Currency';

    return DoubleBackToCloseWrapper(
      child: DefaultTabController(
        length: _currentLength,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              loc.appTitle,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            centerTitle: false,
            actions: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    toggleLabel,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 1),
                  Transform.scale(
                    scale: 0.7,
                    child: Switch(
                      value: isNewCurrency,
                      activeTrackColor: AppColors.primary.withValues(alpha: 0.5),
                      activeThumbColor: AppColors.primary,
                      onChanged: (val) {
                        ref.read(newCurrencyModeProvider.notifier).state = val;
                      },
                    ),
                  ),
                ],
              ),
              IconButton(
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.symmetric(horizontal: 5.0),
                icon: const Icon(Icons.calculate_outlined),
                tooltip: loc.oldCurrency,
                onPressed: () {
                  _showOldCurrencyConverterBottomSheet(context);
                },
              ),
              IconButton(
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.symmetric(horizontal: 5.0),
                icon: const Icon(Icons.settings),
                onPressed: () {
                  context.push(AppRoutes.settings);
                },
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              isScrollable: false,
              labelColor: AppColors.primary,
              unselectedLabelColor: Colors.grey,
              indicatorColor: AppColors.primary,
              tabs: [
                Tab(text: loc.damascus),
                if (hasHassakah) Tab(text: loc.alhasakah),
                Tab(text: loc.gold),
              ],
            ),
          ),
          body: Column(
            children: [
              homeState.maybeWhen(
                data: (snapshot) => _buildHeaderRow(context, snapshot.lastUpdated),
                orElse: () => const SizedBox.shrink(),
              ),
              Expanded(
                child: homeState.when(
                  data: (snapshot) {
                    return TabBarView(
                      controller: _tabController,
                      children: [
                        _CurrenciesList(
                          currencies: snapshot.currencies,
                          isNewCurrency: isNewCurrency,
                          isDamascus: true,
                        ),
                        if (hasHassakah)
                          _CurrenciesList(
                            currencies: snapshot.currencies,
                            isNewCurrency: isNewCurrency,
                            isDamascus: false,
                          ),
                        _GoldList(
                          gold: snapshot.gold,
                          isNewCurrency: isNewCurrency,
                        ),
                      ],
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, st) => Center(child: Text('Error: $e')),
                ),
              ),
              const BannerAdWidget(),
            ],
          ),
        ),
      ),
    );
  }

  void _showOldCurrencyConverterBottomSheet(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 48), // Spacer to balance close button
                  Text(
                    loc.oldCurrency,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Expanded(
              child: _OldNewCurrencyConverter(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderRow(BuildContext context, DateTime lastUpdated) {
    final isOnline = ref.watch(connectionStatusProvider);
    final loc = AppLocalizations.of(context)!;
    final formattedTime = DateFormat('yyyy-MM-dd HH:mm:ss').format(lastUpdated);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOnline ? AppColors.success : AppColors.textSecondary,
            ),
          ).animate(
            onPlay: (controller) => controller.repeat(reverse: true),
          ).scale(
            begin: const Offset(0.8, 0.8),
            end: const Offset(1.3, 1.3),
            duration: 1000.ms,
            curve: Curves.easeInOut,
          ).fadeIn(duration: 1000.ms),
          const SizedBox(width: 8),
          Text(
            '${loc.lastUpdated}: $formattedTime',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _CurrenciesList extends StatelessWidget {
  final List<Currency> currencies;
  final bool isNewCurrency;
  final bool isDamascus;

  const _CurrenciesList({
    required this.currencies,
    required this.isNewCurrency,
    required this.isDamascus,
  });

  @override
  Widget build(BuildContext context) {
    if (currencies.isEmpty) {
      return const Center(child: Text('No currencies available.'));
    }

    // Insert an ad after every 3 currencies
    final adInterval = 3;
    final adCount = currencies.length ~/ adInterval;
    final itemsCount = currencies.length + adCount;

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: itemsCount,
      itemBuilder: (context, index) {
        // Since we insert after every 3 currencies, the ads appear at positions 3, 7, 11, etc.
        // Index is an ad if (index + 1) % (adInterval + 1) == 0
        if ((index + 1) % (adInterval + 1) == 0) {
          return const NativeAdWidget();
        }

        // Subtract the number of ads before this index to get the actual currency index
        final adsBefore = index ~/ (adInterval + 1);
        final currencyIndex = index - adsBefore;

        if (currencyIndex >= currencies.length) {
          return const SizedBox.shrink();
        }

        final currency = currencies[currencyIndex];
        return RepaintBoundary(
          child: _CurrencyCard(
            currency: currency,
            isNewCurrency: isNewCurrency,
            isDamascus: isDamascus,
          ).animate().fadeIn().slideY(begin: 0.1, duration: 300.ms),
        );
      },
    );
  }
}

class _GoldList extends StatelessWidget {
  final Gold gold;
  final bool isNewCurrency;

  const _GoldList({
    required this.gold,
    required this.isNewCurrency,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _GoldCard(title: loc.gold24, karat: 24, price: gold.k24, isNewCurrency: isNewCurrency),
        _GoldCard(title: loc.gold22, karat: 22, price: gold.k22, isNewCurrency: isNewCurrency),
        _GoldCard(title: loc.gold21, karat: 21, price: gold.k21, isNewCurrency: isNewCurrency),
        _GoldCard(title: loc.gold18, karat: 18, price: gold.k18, isNewCurrency: isNewCurrency),
        _GoldCard(title: loc.gold14, karat: 14, price: gold.k14, isNewCurrency: isNewCurrency),
        const SizedBox(height: 16),
        const NativeAdWidget(),
      ],
    );
  }
}

class _GoldCard extends StatelessWidget {
  final String title;
  final int karat;
  final GoldPrice price;
  final bool isNewCurrency;

  const _GoldCard({
    required this.title,
    required this.karat,
    required this.price,
    required this.isNewCurrency,
  });

  @override
  Widget build(BuildContext context) {
    final divisor = isNewCurrency ? 100.0 : 1.0;
    final buy = price.buy / divisor;
    final sell = price.sell / divisor;

    Color directionColor;
    IconData directionIcon;
    if (price.change > 0) {
      directionColor = AppColors.success;
      directionIcon = Icons.trending_up;
    } else if (price.change < 0) {
      directionColor = AppColors.error;
      directionIcon = Icons.trending_down;
    } else {
      directionColor = AppColors.stable;
      directionIcon = Icons.trending_flat;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.08),
              Colors.white.withValues(alpha: 0.02),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFD4AF37).withValues(alpha: 0.03),
              blurRadius: 15,
              spreadRadius: 2,
            )
          ],
        ),
        padding: const EdgeInsets.all(16.0),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppLocalizations.of(context)!.buy,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          formatPrice(buy, isNewCurrency),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Row(
                        children: [
                          const Expanded(child: Divider(height: 1, color: Colors.white12)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Icon(directionIcon, color: directionColor, size: 26)
                                .animate(onPlay: (controller) => controller.repeat(reverse: true))
                                .scaleXY(begin: 0.88, end: 1.12, duration: 1000.ms, curve: Curves.easeInOut),
                          ),
                          const Expanded(child: Divider(height: 1, color: Colors.white12)),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppLocalizations.of(context)!.sell,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          formatPrice(sell, isNewCurrency),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: Colors.white24,
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 110,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GoldIngotWidget(
                      width: 100,
                      height: 70,
                      karat: karat,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: const Color(0xFFFFDF73),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrencyCard extends StatelessWidget {
  final Currency currency;
  final bool isNewCurrency;
  final bool isDamascus;

  const _CurrencyCard({
    required this.currency,
    required this.isNewCurrency,
    required this.isDamascus,
  });

  @override
  Widget build(BuildContext context) {
    final rate = isDamascus ? currency.damascus : currency.hassakah;
    final divisor = isNewCurrency ? 100.0 : 1.0;
    final buy = rate.buy / divisor;
    final sell = rate.sell / divisor;
    
    Color directionColor;
    IconData directionIcon;
    if (rate.change > 0) {
      directionColor = AppColors.success;
      directionIcon = Icons.trending_up;
    } else if (rate.change < 0) {
      directionColor = AppColors.error;
      directionIcon = Icons.trending_down;
    } else {
      directionColor = AppColors.stable;
      directionIcon = Icons.trending_flat;
    }

    final locale = Localizations.localeOf(context).languageCode;
    final currencyName = CurrencyUtils.getName(currency.code, locale);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          _showCalculatorBottomSheet(context, currency, rate, isNewCurrency);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppLocalizations.of(context)!.buy,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                          Text(
                            formatPrice(buy, isNewCurrency),
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6.0),
                        child: Row(
                          children: [
                            const Expanded(child: Divider(height: 1, color: Colors.white12)),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8.0),
                              child: Icon(directionIcon, color: directionColor, size: 26)
                                  .animate(onPlay: (controller) => controller.repeat(reverse: true))
                                  .scaleXY(begin: 0.88, end: 1.12, duration: 1000.ms, curve: Curves.easeInOut),
                            ),
                            const Expanded(child: Divider(height: 1, color: Colors.white12)),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppLocalizations.of(context)!.sell,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Colors.white70,
                            ),
                          ),
                          Text(
                            formatPrice(sell, isNewCurrency),
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: Colors.white24,
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 80,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        currency.flag,
                        style: const TextStyle(fontSize: 52),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        currencyName,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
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

  void _showCalculatorBottomSheet(BuildContext context, Currency currency, CurrencyRate rate, bool isNewCurrency) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CalculatorSheet(
        currency: currency,
        rate: rate,
        isNewCurrency: isNewCurrency,
      ),
    ).then((_) {
      // The calculator is a self-contained task — closing it is a natural
      // transition point, which is exactly where AdMob recommends placing an
      // interstitial. Cooldown + per-session cap are enforced inside the
      // service, so this never spams.
      AdsService().showInterstitialAd();
    });
  }
}

class _CalculatorSheet extends StatefulWidget {
  final Currency currency;
  final CurrencyRate rate;
  final bool isNewCurrency;

  const _CalculatorSheet({
    required this.currency,
    required this.rate,
    required this.isNewCurrency,
  });

  @override
  State<_CalculatorSheet> createState() => _CalculatorSheetState();
}

class _CalculatorSheetState extends State<_CalculatorSheet> {
  String _inputValue = '';
  late double _rateVal;
  bool _useBuyRate = true;
  bool _isSwapped = false;

  @override
  void initState() {
    super.initState();
    _updateRate();
  }

  void _updateRate() {
    final divisor = widget.isNewCurrency ? 100.0 : 1.0;
    _rateVal = _useBuyRate ? (widget.rate.buy / divisor) : (widget.rate.sell / divisor);
  }

  void _onKeyPress(String key) {
    setState(() {
      if (key == 'C') {
        _inputValue = '';
      } else if (key == '⌫') {
        if (_inputValue.isNotEmpty) {
          _inputValue = _inputValue.substring(0, _inputValue.length - 1);
        }
      } else if (key == '.') {
        if (!_inputValue.contains('.')) {
          _inputValue = _inputValue.isEmpty ? '0.' : '$_inputValue.';
        }
      } else {
        if (_inputValue.length < 12) {
          _inputValue += key;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final sypLabel = widget.isNewCurrency ? loc.newCurrency : 'SYP';
    
    final inputValParsed = double.tryParse(_inputValue) ?? 0.0;
    
    final outputValue = _isSwapped 
        ? (_rateVal > 0 ? inputValParsed / _rateVal : 0.0)
        : inputValParsed * _rateVal;

    final locale = Localizations.localeOf(context).languageCode;
    final currencyName = CurrencyUtils.getName(widget.currency.code, locale);

    final inputTitle = _isSwapped ? sypLabel : '$currencyName (${widget.currency.code})';
    final outputTitle = _isSwapped ? '$currencyName (${widget.currency.code})' : sypLabel;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: _useBuyRate,
                        activeThumbColor: AppColors.success,
                        inactiveThumbColor: AppColors.error,
                        inactiveTrackColor: AppColors.error.withValues(alpha: 0.5),
                        onChanged: (val) {
                          setState(() {
                            _useBuyRate = val;
                            _updateRate();
                          });
                        },
                      ),
                    ),
                    Text(
                      _useBuyRate ? loc.buy : loc.sell,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      loc.calculator,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Card(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      elevation: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                _isSwapped
                                    ? const SyrianFlagWidget(width: 24, height: 16, borderRadius: 2)
                                    : Text(widget.currency.flag, style: const TextStyle(fontSize: 18)),
                                const SizedBox(width: 8),
                                Text(
                                  inputTitle,
                                  style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                            const Icon(Icons.arrow_downward, color: AppColors.primary, size: 18),
                          ],
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            formatInput(_inputValue),
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.0),
                          child: Divider(color: Colors.white12, height: 1),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                _isSwapped
                                    ? Text(widget.currency.flag, style: const TextStyle(fontSize: 18))
                                    : const SyrianFlagWidget(width: 24, height: 16, borderRadius: 2),
                                const SizedBox(width: 8),
                                Text(
                                  outputTitle,
                                  style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                            InkWell(
                              onTap: () {
                                setState(() {
                                  _isSwapped = !_isSwapped;
                                  _inputValue = '';
                                });
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.swap_vert, color: AppColors.primary, size: 20),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            formatPrice(outputValue, widget.isNewCurrency),
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                            maxLines: 1,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    _isSwapped
                                        ? const SyrianFlagWidget(width: 24, height: 16, borderRadius: 2)
                                        : Text(widget.currency.flag, style: const TextStyle(fontSize: 18)),
                                    const SizedBox(width: 8),
                                    Text(
                                      inputTitle,
                                      style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                                const Icon(Icons.arrow_downward, color: AppColors.primary, size: 18),
                              ],
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                formatInput(_inputValue),
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8.0),
                              child: Divider(color: Colors.white12, height: 1),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    _isSwapped
                                        ? Text(widget.currency.flag, style: const TextStyle(fontSize: 18))
                                        : const SyrianFlagWidget(width: 24, height: 16, borderRadius: 2),
                                    const SizedBox(width: 8),
                                    Text(
                                      outputTitle,
                                      style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      _isSwapped = !_isSwapped;
                                      _inputValue = '';
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.swap_vert, color: AppColors.primary, size: 20),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                formatPrice(outputValue, widget.isNewCurrency),
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: MediaQuery.of(context).size.height < 700 ? 2.2 : 1.8,
                crossAxisSpacing: 10,
                mainAxisSpacing: 8,
              ),
              itemCount: 12,
              itemBuilder: (context, index) {
                final keys = [
                  '1', '2', '3',
                  '4', '5', '6',
                  '7', '8', '9',
                  '.', '0', '⌫',
                ];
                final key = keys[index];
                return ElevatedButton(
                  onPressed: () => _onKeyPress(key),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: key == '⌫' ? AppColors.error.withValues(alpha: 0.15) : AppColors.surface,
                    foregroundColor: key == '⌫' ? AppColors.error : Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    padding: EdgeInsets.zero,
                    elevation: 1,
                  ),
                  child: key == '⌫'
                      ? const Icon(Icons.backspace_outlined, size: 20)
                      : Text(
                          key,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () => _onKeyPress('C'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.surfaceHighlight,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 1,
                  padding: EdgeInsets.zero,
                ),
                child: Text(
                  '${loc.cancel} / C',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _OldNewCurrencyConverter extends StatefulWidget {
  const _OldNewCurrencyConverter();

  @override
  State<_OldNewCurrencyConverter> createState() => _OldNewCurrencyConverterState();
}

class _OldNewCurrencyConverterState extends State<_OldNewCurrencyConverter> {
  String _inputValue = '';
  bool _oldToNew = true;

  void _onKeyPress(String key) {
    setState(() {
      if (key == 'C') {
        _inputValue = '';
      } else if (key == '⌫') {
        if (_inputValue.isNotEmpty) {
          _inputValue = _inputValue.substring(0, _inputValue.length - 1);
        }
      } else if (key == '.') {
        if (!_inputValue.contains('.')) {
          _inputValue = _inputValue.isEmpty ? '0.' : '$_inputValue.';
        }
      } else {
        if (_inputValue.length < 12) {
          _inputValue += key;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final inputValParsed = double.tryParse(_inputValue) ?? 0.0;
    
    final outputValue = _oldToNew 
        ? inputValParsed / 100 
        : inputValParsed * 100;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${loc.oldCurrency} ⇄ ${loc.newCurrency.split(' ').take(2).join(' ')}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        const SyrianFlagWidget(width: 42, height: 28, borderRadius: 4),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Card(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      elevation: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const SyrianFlagWidget(width: 24, height: 16, borderRadius: 2),
                                    const SizedBox(width: 8),
                                    Text(
                                      _oldToNew ? loc.oldCurrency : loc.newCurrency.split(' ').take(2).join(' '),
                                      style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                                const Icon(Icons.arrow_downward, color: AppColors.primary, size: 18),
                              ],
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                formatInput(_inputValue),
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8.0),
                              child: Divider(color: Colors.white12, height: 1),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const SyrianFlagWidget(width: 24, height: 16, borderRadius: 2),
                                    const SizedBox(width: 8),
                                    Text(
                                      _oldToNew ? loc.newCurrency.split(' ').take(2).join(' ') : loc.oldCurrency,
                                      style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      _oldToNew = !_oldToNew;
                                      _inputValue = '';
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.swap_vert, color: AppColors.primary, size: 20),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                formatPrice(outputValue, _oldToNew),
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: MediaQuery.of(context).size.height < 700 ? 2.2 : 1.8,
              crossAxisSpacing: 10,
              mainAxisSpacing: 8,
            ),
            itemCount: 12,
            itemBuilder: (context, index) {
              final keys = [
                '1', '2', '3',
                '4', '5', '6',
                '7', '8', '9',
                '.', '0', '⌫',
              ];
              final key = keys[index];
              return ElevatedButton(
                onPressed: () => _onKeyPress(key),
                style: ElevatedButton.styleFrom(
                  backgroundColor: key == '⌫' ? AppColors.error.withValues(alpha: 0.15) : AppColors.surface,
                  foregroundColor: key == '⌫' ? AppColors.error : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: EdgeInsets.zero,
                  elevation: 1,
                ),
                child: key == '⌫'
                    ? const Icon(Icons.backspace_outlined, size: 20)
                    : Text(
                        key,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
              );
            },
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: () => _onKeyPress('C'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.surfaceHighlight,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 1,
              ),
              child: Text(
                '${loc.cancel} / C',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}


