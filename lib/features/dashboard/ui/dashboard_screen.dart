import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/dashboard_bloc.dart';
import '../data/dashboard_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateTime _from = DateTime.now().copyWith(
      day: 1, hour: 0, minute: 0, second: 0, millisecond: 0);
  DateTime _to = DateTime.now();
  String _preset = 'month';

  @override
  void initState() {
    super.initState();
    // addPostFrameCallback ensures the BLoC tree is fully built before dispatching
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    context.read<DashboardBloc>().add(DashboardLoad(from: _from, to: _to));
  }

  void _selectPreset(String preset) {
    final now = DateTime.now();
    setState(() {
      _preset = preset;
      switch (preset) {
        case 'today':
          _from = DateTime(now.year, now.month, now.day);
          _to = now;
        case 'week':
          _from = now.subtract(Duration(days: now.weekday - 1));
          _from = DateTime(_from.year, _from.month, _from.day);
          _to = now;
        case 'month':
          _from = DateTime(now.year, now.month, 1);
          _to = now;
        case 'year':
          _from = DateTime(now.year, 1, 1);
          _to = now;
      }
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'today', label: Text('Bugun')),
              ButtonSegment(value: 'week', label: Text('Hafta')),
              ButtonSegment(value: 'month', label: Text('Oy')),
              ButtonSegment(value: 'year', label: Text('Yil')),
            ],
            selected: {_preset},
            onSelectionChanged: (v) => _selectPreset(v.first),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.date_range, size: 16),
            label: Text('${formatDate(_from)} — ${formatDate(_to)}'),
            onPressed: _pickDateRange,
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.error != null) {
            return Center(
                child: Text('Xatolik: ${state.error}',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.error)));
          }
          if (state.stats == null) {
            return const Center(child: Text('Ma\'lumot yo\'q'));
          }
          return _DashboardContent(state: state);
        },
      ),
    );
  }

  Future<void> _pickDateRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (range != null) {
      setState(() {
        _from = range.start;
        _to = range.end;
        _preset = 'custom';
      });
      _load();
    }
  }
}

class _DashboardContent extends StatelessWidget {
  final DashboardState state;
  const _DashboardContent({required this.state});

  @override
  Widget build(BuildContext context) {
    final stats = state.stats!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kassadagi pul — alohida, top banner
          _CashRegisterCard(amount: stats.cashInRegister),
          const SizedBox(height: 12),
          // Stats — ikki qatorli grid
          _StatsGrid(stats: stats, saleCount: state.stats!.saleCount),
          const SizedBox(height: 20),
          // Charts row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Grafik
              Expanded(
                flex: 3,
                child: _PanelCard(
                  title: 'Kunlik tushum',
                  child: SizedBox(
                    height: 220,
                    child: state.dailyStats.isEmpty
                        ? const Center(
                            child: Text('Ma\'lumot yo\'q',
                                style: TextStyle(
                                    color: AppColors.textTertiary,
                                    fontSize: 13)))
                        : _RevenueChart(stats: state.dailyStats),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Qarzdorlar
              SizedBox(
                width: 280,
                child: _PanelCard(
                  title: 'Qarzdorlar',
                  child: state.topDebtors.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('Qarzdor yo\'q',
                              style: TextStyle(
                                  color: AppColors.textTertiary,
                                  fontSize: 13)),
                        )
                      : Column(
                          children: state.topDebtors
                              .take(8)
                              .map((c) => _DebtorRow(client: c))
                              .toList(),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Stats Grid ────────────────────────────────────────────
class _StatsGrid extends StatelessWidget {
  final DashboardStats stats;
  final int saleCount;
  const _StatsGrid({required this.stats, required this.saleCount});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Qator 1: tushum
        Row(children: [
          _StatCard(
            label: 'Umumiy tushum',
            value: formatCurrency(stats.totalRevenue),
            sub: '$saleCount ta savdo',
            valueColor: AppColors.success,
          ),
          const SizedBox(width: 8),
          _StatCard(
            label: 'Naqd',
            value: formatCurrency(stats.cashRevenue),
            valueColor: AppColors.text,
          ),
          const SizedBox(width: 8),
          _StatCard(
            label: 'Plastik',
            value: formatCurrency(stats.cardRevenue),
            valueColor: AppColors.text,
          ),
          const SizedBox(width: 8),
          _StatCard(
            label: 'Nasiya (yangi)',
            value: formatCurrency(stats.debtRevenue),
            valueColor: AppColors.warning,
          ),
        ]),
        const SizedBox(height: 8),
        // Qator 2: qarzlar
        Row(children: [
          _StatCard(
            label: 'Mijozlar qarzi (jami)',
            value: formatCurrency(stats.totalClientDebt),
            valueColor: stats.totalClientDebt > 0
                ? AppColors.error
                : AppColors.text,
          ),
          const SizedBox(width: 8),
          _StatCard(
            label: 'Tashkilot qarzi (qolgan)',
            value: formatCurrency(stats.totalOrgDebt),
            valueColor:
                stats.totalOrgDebt > 0 ? AppColors.error : AppColors.text,
          ),
          const SizedBox(width: 8),
          const Expanded(child: SizedBox()), // placeholder
          const SizedBox(width: 8),
          const Expanded(child: SizedBox()), // placeholder
        ]),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final Color? valueColor;

  const _StatCard({
    required this.label,
    required this.value,
    this.sub,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.bg,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.1),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: valueColor ?? AppColors.text,
                letterSpacing: -0.3,
              ),
            ),
            if (sub != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  sub!,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textTertiary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Panel Card ────────────────────────────────────────────
class _PanelCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _PanelCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Text(
              title,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.3),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: child,
          ),
        ],
      ),
    );
  }
}

// ─── Debtor Row ────────────────────────────────────────────
class _DebtorRow extends StatelessWidget {
  final dynamic client;
  const _DebtorRow({required this.client});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              client.fullName,
              style: const TextStyle(fontSize: 13, color: AppColors.text),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            formatCurrency(client.totalDebt),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Cash Register Card ────────────────────────────────────
class _CashRegisterCard extends StatelessWidget {
  final double amount;
  const _CashRegisterCard({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: amount >= 0 ? AppColors.successLight : AppColors.errorLight,
        border: Border.all(
          color: amount >= 0
              ? AppColors.success.withValues(alpha: 0.25)
              : AppColors.error.withValues(alpha: 0.25),
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: amount >= 0
                  ? AppColors.success.withValues(alpha: 0.12)
                  : AppColors.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(
              Icons.account_balance_wallet,
              size: 18,
              color: amount >= 0 ? AppColors.success : AppColors.error,
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'KASSADAGI NAQD PUL',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                formatCurrency(amount),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: amount >= 0 ? AppColors.success : AppColors.error,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Formula tushuntirish
          DefaultTextStyle(
            style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: const [
                Text('Savdodan naqd  +'),
                Text('Mijoz qaytargan naqd  +'),
                Text('Tashkilot qarziga naqd  −'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RevenueChart extends StatelessWidget {
  final List<DailyStat> stats;
  const _RevenueChart({required this.stats});

  @override
  Widget build(BuildContext context) {
    final maxY = stats.isEmpty
        ? 1.0
        : stats.map((s) => s.revenue).reduce((a, b) => a > b ? a : b);

    return BarChart(
      BarChartData(
        maxY: maxY * 1.25,
        barGroups: stats.asMap().entries.map((e) {
          return BarChartGroupData(
            x: e.key,
            barRods: [
              BarChartRodData(
                toY: e.value.revenue,
                color: AppColors.accent,
                width: stats.length > 20 ? 5 : 12,
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(2)),
              ),
            ],
          );
        }).toList(),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 56,
              getTitlesWidget: (v, _) => Text(
                _formatYAxis(v),
                style: const TextStyle(
                    fontSize: 10, color: AppColors.textTertiary),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= stats.length) return const SizedBox();
                if (stats.length > 15 && i % 5 != 0) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${stats[i].date.day}',
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textTertiary),
                  ),
                );
              },
            ),
          ),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.border, strokeWidth: 1),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.text,
            tooltipRoundedRadius: 4,
            getTooltipItem: (group, _, rod, __) => BarTooltipItem(
              formatCurrency(rod.toY),
              const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }

  String _formatYAxis(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}k';
    return v.toStringAsFixed(0);
  }
}
