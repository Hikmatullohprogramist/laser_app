import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/org_debts_bloc.dart';
import '../data/org_debts_repository.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/formatters.dart';

class OrgDebtsScreen extends StatelessWidget {
  const OrgDebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OrgDebtsBloc, OrgDebtsState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Tashkilot qarzlari'),
            actions: [
              FilledButton.icon(
                onPressed: () => _showAddDebt(context, null),
                icon: const Icon(Icons.add),
                label: const Text('Qarz qo\'shish'),
              ),
              const SizedBox(width: 16),
            ],
          ),
          body: switch (state) {
            OrgDebtsLoading() =>
              const Center(child: CircularProgressIndicator()),
            OrgDebtsError(:final message) => Center(
                child: Text('Xatolik: $message',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.error))),
            OrgDebtsLoaded(:final debts) => debts.isEmpty
                ? const Center(child: Text('Hali qarz kiritilmagan'))
                : _DebtsList(debts: debts),
            _ => const SizedBox.shrink(),
          },
        );
      },
    );
  }

  void _showAddDebt(BuildContext context, OrgDebt? debt) {
    showDialog(
      context: context,
      builder: (_) => _OrgDebtFormDialog(
          debt: debt, bloc: context.read<OrgDebtsBloc>()),
    );
  }
}

class _DebtsList extends StatelessWidget {
  final List<OrgDebtWithPayments> debts;
  const _DebtsList({required this.debts});

  double get _totalRemaining =>
      debts.fold(0.0, (s, d) => s + d.remaining);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        // Summary bar
        Container(
          width: double.infinity,
          color: cs.errorContainer,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              const Icon(Icons.account_balance_outlined),
              const SizedBox(width: 8),
              Text(
                'Umumiy qarz: ${formatCurrency(_totalRemaining)}',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: cs.onErrorContainer,
                    fontSize: 16),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: debts.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _DebtCard(item: debts[i]),
          ),
        ),
      ],
    );
  }
}

class _DebtCard extends StatefulWidget {
  final OrgDebtWithPayments item;
  const _DebtCard({required this.item});

  @override
  State<_DebtCard> createState() => _DebtCardState();
}

class _DebtCardState extends State<_DebtCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final debt = widget.item.debt;
    final cs = Theme.of(context).colorScheme;
    final progress = debt.totalAmount > 0
        ? (debt.paidAmount / debt.totalAmount).clamp(0.0, 1.0)
        : 0.0;
    final isPaid = widget.item.remaining <= 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(debt.creditorName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                          if (isPaid) ...[
                            const SizedBox(width: 8),
                            Chip(
                              label: const Text('To\'landi'),
                              backgroundColor: Colors.green.shade100,
                              labelStyle:
                                  const TextStyle(color: Colors.green),
                              padding: EdgeInsets.zero,
                            ),
                          ],
                        ],
                      ),
                      if (debt.description != null)
                        Text(debt.description!,
                            style: Theme.of(context).textTheme.bodySmall),
                      if (debt.dueDate != null)
                        Text(
                          'Muddat: ${formatDate(debt.dueDate!)}',
                          style: TextStyle(
                            color: debt.dueDate!.isBefore(DateTime.now()) &&
                                    !isPaid
                                ? cs.error
                                : null,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (!isPaid)
                      Text(
                        formatCurrency(widget.item.remaining),
                        style: TextStyle(
                            color: cs.error,
                            fontWeight: FontWeight.bold,
                            fontSize: 16),
                      ),
                    Text(
                      'Jami: ${formatCurrency(debt.totalAmount)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (debt.dollarAmount != null)
                      Text(
                        '\$ ${debt.dollarAmount!.toStringAsFixed(2)}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                                color: Colors.blue,
                                fontWeight: FontWeight.w600),
                      ),
                    Text(
                      'To\'langan: ${formatCurrency(debt.paidAmount)}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: Colors.green),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
                value: progress.toDouble(),
                backgroundColor: cs.surfaceContainerHighest),
            const SizedBox(height: 8),
            Row(
              children: [
                if (!isPaid)
                  TextButton.icon(
                    icon: const Icon(Icons.payments, size: 16),
                    label: const Text('To\'lash'),
                    onPressed: () => _showPayDialog(context),
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Tahrirlash'),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => _OrgDebtFormDialog(
                          debt: debt, bloc: context.read<OrgDebtsBloc>()),
                    );
                  },
                ),
                TextButton.icon(
                  icon: Icon(Icons.delete_outline,
                      size: 16, color: cs.error),
                  label: Text("O'chirish",
                      style: TextStyle(color: cs.error)),
                  onPressed: () => _confirmDelete(context),
                ),
                if (widget.item.payments.isNotEmpty)
                  TextButton.icon(
                    icon: Icon(_expanded
                        ? Icons.expand_less
                        : Icons.expand_more,
                        size: 16),
                    label: Text(_expanded ? 'Yopish' : 'Tarix'),
                    onPressed: () =>
                        setState(() => _expanded = !_expanded),
                  ),
              ],
            ),
            if (_expanded && widget.item.payments.isNotEmpty) ...[
              const Divider(),
              ...widget.item.payments.map((p) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Icon(
                            p.paymentMethod == 'cash'
                                ? Icons.money
                                : Icons.credit_card,
                            size: 16),
                        const SizedBox(width: 4),
                        Text(formatCurrency(p.amount),
                            style: const TextStyle(
                                fontWeight: FontWeight.w500)),
                        const SizedBox(width: 8),
                        Text(formatDateTime(p.paidAt),
                            style: Theme.of(context).textTheme.bodySmall),
                        if (p.note != null) ...[
                          const SizedBox(width: 8),
                          Text('— ${p.note}',
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }

  void _showPayDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => _PayOrgDebtDialog(
          item: widget.item, bloc: context.read<OrgDebtsBloc>()),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('O\'chirish'),
        content: Text(
            '"${widget.item.debt.creditorName}" qarzini o\'chirasizmi?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Bekor')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () {
              context
                  .read<OrgDebtsBloc>()
                  .add(OrgDebtDelete(widget.item.debt.id));
              Navigator.pop(context);
            },
            child: const Text('O\'chirish'),
          ),
        ],
      ),
    );
  }
}

class _OrgDebtFormDialog extends StatefulWidget {
  final OrgDebt? debt;
  final OrgDebtsBloc bloc;
  const _OrgDebtFormDialog({this.debt, required this.bloc});

  @override
  State<_OrgDebtFormDialog> createState() => _OrgDebtFormDialogState();
}

class _OrgDebtFormDialogState extends State<_OrgDebtFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _creditorCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _dollarCtrl;
  DateTime? _dueDate;

  @override
  void initState() {
    super.initState();
    _creditorCtrl = TextEditingController(text: widget.debt?.creditorName);
    _descCtrl = TextEditingController(text: widget.debt?.description ?? '');
    _amountCtrl = TextEditingController(
        text: widget.debt?.totalAmount.toStringAsFixed(0) ?? '');
    _dollarCtrl = TextEditingController(
        text: widget.debt?.dollarAmount?.toStringAsFixed(2) ?? '');
    _dueDate = widget.debt?.dueDate;
  }

  @override
  void dispose() {
    _creditorCtrl.dispose();
    _descCtrl.dispose();
    _amountCtrl.dispose();
    _dollarCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.parse(_amountCtrl.text.trim());
    final dollar = double.tryParse(_dollarCtrl.text.trim());
    if (widget.debt == null) {
      widget.bloc.add(OrgDebtAdd(
        creditorName: _creditorCtrl.text.trim(),
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        totalAmount: amount,
        dollarAmount: dollar,
        dueDate: _dueDate,
      ));
    } else {
      widget.bloc.add(OrgDebtUpdate(
        debt: widget.debt!,
        creditorName: _creditorCtrl.text.trim(),
        description: _descCtrl.text.trim().isEmpty
            ? null
            : _descCtrl.text.trim(),
        totalAmount: amount,
        dollarAmount: dollar,
        dueDate: _dueDate,
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.debt == null ? 'Yangi qarz' : 'Qarzni tahrirlash'),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _creditorCtrl,
                decoration:
                    const InputDecoration(labelText: 'Kreditor nomi'),
                autofocus: true,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Majburiy' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                decoration:
                    const InputDecoration(labelText: 'Tavsif (ixtiyoriy)'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _amountCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Qarz miqdori', suffixText: 'so\'m'),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Majburiy';
                        if (double.tryParse(v.trim()) == null)
                          return 'Son kiriting';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _dollarCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Dollar miqdori',
                          suffixText: '\$',
                          hintText: 'Ixtiyoriy'),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      validator: (v) {
                        if (v != null &&
                            v.trim().isNotEmpty &&
                            double.tryParse(v.trim()) == null)
                          return 'Son kiriting';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(_dueDate == null
                        ? 'Muddat belgilanmagan'
                        : 'Muddat: ${formatDate(_dueDate!)}'),
                  ),
                  TextButton(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _dueDate ?? DateTime.now(),
                        firstDate: DateTime.now()
                            .subtract(const Duration(days: 365)),
                        lastDate: DateTime.now()
                            .add(const Duration(days: 365 * 5)),
                      );
                      if (d != null) setState(() => _dueDate = d);
                    },
                    child: const Text('Belgilash'),
                  ),
                  if (_dueDate != null)
                    IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () => setState(() => _dueDate = null),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Bekor')),
        FilledButton(onPressed: _save, child: const Text('Saqlash')),
      ],
    );
  }
}

class _PayOrgDebtDialog extends StatefulWidget {
  final OrgDebtWithPayments item;
  final OrgDebtsBloc bloc;
  const _PayOrgDebtDialog({required this.item, required this.bloc});

  @override
  State<_PayOrgDebtDialog> createState() => _PayOrgDebtDialogState();
}

class _PayOrgDebtDialogState extends State<_PayOrgDebtDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _method = 'cash';

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    widget.bloc.add(OrgDebtPay(
      orgDebtId: widget.item.debt.id,
      amount: double.parse(_amountCtrl.text.trim()),
      paymentMethod: _method,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
    ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.item.debt.creditorName} — to\'lash'),
      content: SizedBox(
        width: 320,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                  'Qolgan qarz: ${formatCurrency(widget.item.remaining)}',
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountCtrl,
                decoration: const InputDecoration(
                    labelText: 'To\'lov miqdori',
                    suffixText: 'so\'m'),
                keyboardType: TextInputType.number,
                autofocus: true,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Majburiy';
                  final amt = double.tryParse(v.trim());
                  if (amt == null || amt <= 0) return 'Noto\'g\'ri';
                  if (amt > widget.item.remaining) return 'Qarzdan oshib ketadi';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'cash', label: Text('Naqd')),
                  ButtonSegment(value: 'card', label: Text('Plastik')),
                ],
                selected: {_method},
                onSelectionChanged: (v) =>
                    setState(() => _method = v.first),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteCtrl,
                decoration:
                    const InputDecoration(labelText: 'Izoh (ixtiyoriy)'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Bekor')),
        FilledButton(onPressed: _save, child: const Text('To\'lash')),
      ],
    );
  }
}
