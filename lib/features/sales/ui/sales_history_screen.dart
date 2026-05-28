import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/sales_history_bloc.dart';
import '../data/sales_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/di/injection.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  DateTime _from = DateTime.now().copyWith(
      hour: 0, minute: 0, second: 0, millisecond: 0);
  DateTime _to = DateTime.now();
  String _preset = 'today';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SalesHistoryBloc(getIt<SalesRepository>())
        ..add(SalesHistoryLoad(from: _from, to: _to)),
      child: _SalesHistoryView(
        from: _from,
        to: _to,
        preset: _preset,
        onPreset: _selectPreset,
        onDateRange: _pickDateRange,
      ),
    );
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
          _from = DateTime(now.year, now.month, now.day)
              .subtract(Duration(days: now.weekday - 1));
          _to = now;
        case 'month':
          _from = DateTime(now.year, now.month, 1);
          _to = now;
      }
    });
  }

  void _pickDateRange(BuildContext ctx) async {
    final range = await showDateRangePicker(
      context: ctx,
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
    }
  }
}

class _SalesHistoryView extends StatelessWidget {
  final DateTime from;
  final DateTime to;
  final String preset;
  final ValueChanged<String> onPreset;
  final ValueChanged<BuildContext> onDateRange;

  const _SalesHistoryView({
    required this.from,
    required this.to,
    required this.preset,
    required this.onPreset,
    required this.onDateRange,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SalesHistoryBloc, SalesHistoryState>(
      builder: (context, state) {
        return Column(
          children: [
            // Filter bar
            _FilterBar(
              preset: preset,
              from: from,
              to: to,
              onPreset: (p) {
                onPreset(p);
                final now = DateTime.now();
                DateTime f, t = now;
                switch (p) {
                  case 'today':
                    f = DateTime(now.year, now.month, now.day);
                  case 'week':
                    f = DateTime(now.year, now.month, now.day)
                        .subtract(Duration(days: now.weekday - 1));
                  case 'month':
                    f = DateTime(now.year, now.month, 1);
                  default:
                    return;
                }
                context
                    .read<SalesHistoryBloc>()
                    .add(SalesHistoryLoad(from: f, to: t));
              },
              onDateRange: () async {
                onDateRange(context);
                // DateRange picked in parent, reload triggered via didUpdateWidget
              },
            ),

            // Summary bar
            if (state.sales.isNotEmpty) _SummaryBar(state: state),

            // List
            Expanded(
              child: state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : state.error != null
                      ? Center(
                          child: Text('Xatolik: ${state.error}',
                              style: const TextStyle(
                                  color: AppColors.error)))
                      : state.sales.isEmpty
                          ? const Center(
                              child: Text(
                                'Bu davrda savdo yo\'q',
                                style: TextStyle(
                                    color: AppColors.textTertiary,
                                    fontSize: 14),
                              ),
                            )
                          : _SalesList(sales: state.sales),
            ),
          ],
        );
      },
    );
  }
}

// ─── Filter Bar ────────────────────────────────────────────
class _FilterBar extends StatelessWidget {
  final String preset;
  final DateTime from;
  final DateTime to;
  final ValueChanged<String> onPreset;
  final VoidCallback onDateRange;

  const _FilterBar({
    required this.preset,
    required this.from,
    required this.to,
    required this.onPreset,
    required this.onDateRange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          _PresetBtn('Bugun', 'today', preset, onPreset),
          const SizedBox(width: 6),
          _PresetBtn('Hafta', 'week', preset, onPreset),
          const SizedBox(width: 6),
          _PresetBtn('Oy', 'month', preset, onPreset),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.date_range, size: 14),
            label: Text(
              preset == 'custom' || preset == 'today'
                  ? '${formatDate(from)} — ${formatDate(to)}'
                  : 'Sana tanlash',
              style: const TextStyle(fontSize: 12),
            ),
            onPressed: onDateRange,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 30),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
          ),
        ],
      ),
    );
  }
}

class _PresetBtn extends StatelessWidget {
  final String label;
  final String value;
  final String current;
  final ValueChanged<String> onTap;

  const _PresetBtn(this.label, this.value, this.current, this.onTap);

  @override
  Widget build(BuildContext context) {
    final active = current == value;
    return InkWell(
      onTap: () => onTap(value),
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.accent : Colors.transparent,
          border: Border.all(
              color: active ? AppColors.accent : AppColors.borderMed),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: active ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

// ─── Summary Bar ───────────────────────────────────────────
class _SummaryBar extends StatelessWidget {
  final SalesHistoryState state;
  const _SummaryBar({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.bgSubtle,
      child: Row(
        children: [
          _SumItem(
              label: '${state.sales.length} ta savdo',
              value: formatCurrency(state.totalAmount),
              valueColor: AppColors.text),
          const SizedBox(width: 24),
          _SumItem(
              label: 'Naqd',
              value: formatCurrency(state.totalCash),
              valueColor: AppColors.success),
          const SizedBox(width: 24),
          _SumItem(
              label: 'Plastik',
              value: formatCurrency(state.totalCard),
              valueColor: AppColors.accent),
          const SizedBox(width: 24),
          _SumItem(
              label: 'Nasiya',
              value: formatCurrency(state.totalDebt),
              valueColor: AppColors.warning),
        ],
      ),
    );
  }
}

class _SumItem extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  const _SumItem(
      {required this.label, required this.value, required this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('$label: ',
            style: const TextStyle(
                fontSize: 12, color: AppColors.textSecondary)),
        Text(value,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: valueColor)),
      ],
    );
  }
}

// ─── Sales List ────────────────────────────────────────────
class _SalesList extends StatelessWidget {
  final List<SaleWithDetails> sales;
  const _SalesList({required this.sales});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: sales.length,
      separatorBuilder: (context, index) => const SizedBox(height: 6),
      itemBuilder: (_, i) => _SaleRow(sale: sales[i]),
    );
  }
}

class _SaleRow extends StatefulWidget {
  final SaleWithDetails sale;
  const _SaleRow({required this.sale});

  @override
  State<_SaleRow> createState() => _SaleRowState();
}

class _SaleRowState extends State<_SaleRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final sd = widget.sale;
    final p = sd.payment;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          // Header row
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  // Vaqt
                  SizedBox(
                    width: 120,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatDateTime(sd.sale.soldAt),
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  // Mijoz
                  Expanded(
                    child: Text(
                      sd.client.fullName,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Xizmatlar soni
                  Text(
                    '${sd.items.length} xizmat',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(width: 16),
                  // To'lov usullari
                  if (p != null) ...[
                    if (p.cashAmount > 0)
                      _PayChip(
                          label: 'Naqd',
                          value: p.cashAmount,
                          color: AppColors.success),
                    if (p.cardAmount > 0)
                      _PayChip(
                          label: 'Karta',
                          value: p.cardAmount,
                          color: AppColors.accent),
                    if (p.debtAmount > 0)
                      _PayChip(
                          label: 'Nasiya',
                          value: p.debtAmount,
                          color: AppColors.warning),
                  ],
                  const SizedBox(width: 16),
                  // Jami
                  SizedBox(
                    width: 120,
                    child: Text(
                      formatCurrency(sd.sale.totalAmount),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                ],
              ),
            ),
          ),

          // Expanded: items
          if (_expanded) ...[
            const Divider(height: 1),
            Container(
              color: AppColors.bgSubtle,
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Items table header
                  const Row(
                    children: [
                      Expanded(
                          child: Text('Xizmat',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600))),
                      SizedBox(
                          width: 80,
                          child: Text('Miqdor',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600))),
                      SizedBox(
                          width: 100,
                          child: Text('Narx',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600))),
                      SizedBox(
                          width: 110,
                          child: Text('Summa',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ...sd.items.map((item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Expanded(
                                child: Text(
                              // Service name is not directly in SaleItem
                              'Xizmat #${item.serviceId}',
                              style: const TextStyle(fontSize: 12),
                            )),
                            SizedBox(
                                width: 80,
                                child: Text(
                                    item.quantity.toStringAsFixed(
                                        item.quantity % 1 == 0 ? 0 : 1),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(fontSize: 12))),
                            SizedBox(
                                width: 100,
                                child: Text(formatCurrency(item.unitPrice),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(fontSize: 12))),
                            SizedBox(
                                width: 110,
                                child: Text(formatCurrency(item.subtotal),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600))),
                          ],
                        ),
                      )),
                  if (sd.sale.note != null && sd.sale.note!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Izoh: ${sd.sale.note}',
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontStyle: FontStyle.italic)),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PayChip extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  const _PayChip(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        '$label: ${formatCurrency(value)}',
        style: TextStyle(
            fontSize: 11, color: color, fontWeight: FontWeight.w500),
      ),
    );
  }
}
