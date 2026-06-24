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

String formatPrice(double price, bool isNewCurrency) {
  final format = NumberFormat(isNewCurrency ? '#,##0.00' : '#,##0');
  return format.format(price);
}

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _activeTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      setState(() {
        _activeTabIndex = _tabController.index;
      });
      // Show interstitial ad on section change for best practices
      AdsService().showInterstitialAd();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeStateProvider);
    final isNewCurrency = ref.watch(newCurrencyModeProvider);
    final loc = AppLocalizations.of(context)!;

    return DoubleBackToCloseWrapper(
      child: DefaultTabController(
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            title: Text(loc.appTitle),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () {
                  context.push(AppRoutes.settings);
                },
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: AppColors.primary,
              unselectedLabelColor: Colors.grey,
              indicatorColor: AppColors.primary,
              tabs: [
                Tab(text: loc.damascus),
                Tab(text: loc.alhasakah),
                Tab(text: loc.gold),
                Tab(text: loc.oldCurrency),
              ],
            ),
          ),
          body: Column(
            children: [
              // Show combined header toggle only on non-converter tabs
              if (_activeTabIndex != 3)
                homeState.maybeWhen(
                  data: (snapshot) => _buildHeaderRow(context, isNewCurrency, snapshot.lastUpdated),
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
                        _CurrenciesList(
                          currencies: snapshot.currencies,
                          isNewCurrency: isNewCurrency,
                          isDamascus: false,
                        ),
                        _GoldList(
                          gold: snapshot.gold,
                          isNewCurrency: isNewCurrency,
                        ),
                        const _OldNewCurrencyConverter(),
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

  Widget _buildHeaderRow(BuildContext context, bool isNewCurrency, DateTime lastUpdated) {
    final isOnline = ref.watch(connectionStatusProvider);
    final loc = AppLocalizations.of(context)!;
    final formattedTime = DateFormat('yyyy-MM-dd HH:mm:ss').format(lastUpdated);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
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
          Row(
            children: [
              Text(
                loc.newCurrency,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 4),
              Switch(
                value: isNewCurrency,
                activeThumbColor: AppColors.primary,
                onChanged: (val) {
                  ref.read(newCurrencyModeProvider.notifier).state = val;
                },
              ),
            ],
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

    final hasNativeAd = currencies.length > 3;
    final itemsCount = currencies.length + (hasNativeAd ? 1 : 0);

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: itemsCount,
      itemBuilder: (context, index) {
        if (hasNativeAd && index == 3) {
          return const NativeAdWidget();
        }
        final currencyIndex = (hasNativeAd && index > 3) ? index - 1 : index;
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
        _GoldCard(title: loc.gold24, price: gold.k24, isNewCurrency: isNewCurrency),
        _GoldCard(title: loc.gold22, price: gold.k22, isNewCurrency: isNewCurrency),
        _GoldCard(title: loc.gold21, price: gold.k21, isNewCurrency: isNewCurrency),
        _GoldCard(title: loc.gold18, price: gold.k18, isNewCurrency: isNewCurrency),
        const SizedBox(height: 16),
        const NativeAdWidget(),
      ],
    );
  }
}

class _GoldCard extends StatelessWidget {
  final String title;
  final GoldPrice price;
  final bool isNewCurrency;

  const _GoldCard({
    required this.title,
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
      directionIcon = Icons.arrow_upward;
    } else if (price.change < 0) {
      directionColor = AppColors.error;
      directionIcon = Icons.arrow_downward;
    } else {
      directionColor = AppColors.stable;
      directionIcon = Icons.remove;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            const Text(
              '🏆',
              style: TextStyle(fontSize: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Icon(directionIcon, color: directionColor, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      formatPrice(buy, isNewCurrency),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: directionColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${AppLocalizations.of(context)!.sell}: ${formatPrice(sell, isNewCurrency)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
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
      directionIcon = Icons.arrow_upward;
    } else if (rate.change < 0) {
      directionColor = AppColors.error;
      directionIcon = Icons.arrow_downward;
    } else {
      directionColor = AppColors.stable;
      directionIcon = Icons.remove;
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
                const SizedBox(width: 12),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: Colors.white24,
                ),
                const SizedBox(width: 16),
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
                          Row(
                            children: [
                              Icon(directionIcon, color: directionColor, size: 20),
                              const SizedBox(width: 8),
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
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6.0),
                        child: Divider(height: 1, color: Colors.white12),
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
                          Row(
                            children: [
                              Icon(directionIcon, color: directionColor, size: 20),
                              const SizedBox(width: 8),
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
    );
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
  final TextEditingController _foreignCtrl = TextEditingController();
  final TextEditingController _sypCtrl = TextEditingController();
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
    _recalculate();
  }

  void _recalculate() {
    if (_foreignCtrl.text.isNotEmpty) {
      _onForeignChanged(_foreignCtrl.text);
    }
  }

  @override
  void dispose() {
    _foreignCtrl.dispose();
    _sypCtrl.dispose();
    super.dispose();
  }

  void _onForeignChanged(String val) {
    final amount = double.tryParse(val);
    if (amount != null) {
      final syp = amount * _rateVal;
      _sypCtrl.text = formatPrice(syp, widget.isNewCurrency);
    } else {
      _sypCtrl.clear();
    }
  }

  void _onSypChanged(String val) {
    final cleanVal = val.replaceAll(',', '');
    final amount = double.tryParse(cleanVal);
    if (amount != null && _rateVal > 0) {
      final foreign = amount / _rateVal;
      _foreignCtrl.text = foreign.toStringAsFixed(2);
    } else {
      _foreignCtrl.clear();
    }
  }

  void _swapFields() {
    setState(() {
      _isSwapped = !_isSwapped;
      final temp = _foreignCtrl.text;
      _foreignCtrl.text = _sypCtrl.text;
      _sypCtrl.text = temp;
      
      if (_isSwapped) {
        _onSypChanged(_sypCtrl.text);
      } else {
        _onForeignChanged(_foreignCtrl.text);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final sypLabel = widget.isNewCurrency ? loc.newCurrency : 'SYP';
    
    final foreignField = TextField(
      controller: _foreignCtrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: _isSwapped ? _onSypChanged : _onForeignChanged,
      decoration: InputDecoration(
        labelText: '${widget.currency.nameAr} (${widget.currency.code})',
        prefixIcon: const Icon(Icons.money),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    
    final sypField = TextField(
      controller: _sypCtrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: _isSwapped ? _onForeignChanged : _onSypChanged,
      decoration: InputDecoration(
        labelText: sypLabel,
        prefixIcon: const Icon(Icons.account_balance_wallet),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surfaceHighlight,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  loc.calculator,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Row(
                  children: [
                    Text(_useBuyRate ? loc.buy : loc.sell),
                    Switch(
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
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            _isSwapped ? sypField : foreignField,
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: IconButton(
                icon: const Icon(Icons.swap_vert, size: 32, color: AppColors.primary),
                onPressed: _swapFields,
              ),
            ),
            _isSwapped ? foreignField : sypField,
            const SizedBox(height: 24),
          ],
        ),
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
  final TextEditingController _oldCtrl = TextEditingController();
  final TextEditingController _newCtrl = TextEditingController();

  void _onOldChanged(String val) {
    final oldAmount = double.tryParse(val);
    if (oldAmount != null) {
      _newCtrl.text = formatPrice(oldAmount / 100, true);
    } else {
      _newCtrl.clear();
    }
  }

  void _onNewChanged(String val) {
    final cleanVal = val.replaceAll(',', '');
    final newAmount = double.tryParse(cleanVal);
    if (newAmount != null) {
      _oldCtrl.text = formatPrice(newAmount * 100, false);
    } else {
      _oldCtrl.clear();
    }
  }

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: ListView(
        children: [
          const SizedBox(height: 16),
          const Center(
            child: Text(
              '🇸🇾',
              style: TextStyle(fontSize: 80),
            ),
          ),
          const SizedBox(height: 32),
          TextField(
            controller: _oldCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: _onOldChanged,
            decoration: InputDecoration(
              labelText: loc.oldCurrency,
              prefixIcon: const Icon(Icons.money_off),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Icon(Icons.swap_vert, size: 32, color: AppColors.textSecondary),
          ),
          TextField(
            controller: _newCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: _onNewChanged,
            decoration: InputDecoration(
              labelText: loc.newCurrency,
              prefixIcon: const Icon(Icons.attach_money),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 48),
          const NativeAdWidget(),
        ],
      ),
    );
  }
}
