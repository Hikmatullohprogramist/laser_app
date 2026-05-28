import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/sale_bloc.dart';
import '../data/sales_repository.dart';
import '../../clients/data/clients_repository.dart';
import '../../services/data/services_repository.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/di/injection.dart';
import '../../auth/bloc/auth_bloc.dart';
import 'sales_history_screen.dart';

class SaleScreen extends StatelessWidget {
  const SaleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: BlocListener<SaleBloc, SaleState>(
        listenWhen: (p, c) => c.isCompleted && !p.isCompleted,
        listener: (context, state) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Savdo muvaffaqiyatli yakunlandi!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );
          context.read<SaleBloc>().add(SaleReset());
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Savdo'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Yangi savdo'),
                Tab(text: 'Tarix'),
              ],
            ),
            actions: [
              BlocBuilder<SaleBloc, SaleState>(
                builder: (context, state) {
                  if (state.items.isEmpty && state.selectedClient == null) {
                    return const SizedBox.shrink();
                  }
                  return TextButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Tozalash'),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Savatni tozalash'),
                          content: const Text(
                              'Barcha ma\'lumotlar o\'chadi. Davom etasizmi?'),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Bekor')),
                            FilledButton(
                              onPressed: () {
                                context.read<SaleBloc>().add(SaleReset());
                                Navigator.pop(context);
                              },
                              child: const Text('Ha'),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: const TabBarView(
            children: [
              _SaleBody(),
              SalesHistoryScreen(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaleBody extends StatelessWidget {
  const _SaleBody();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Left panel: Client + Services
        Expanded(
          flex: 5,
          child: Column(
            children: [
              _ClientSelector(),
              const Divider(height: 1),
              Expanded(child: _ServicePicker()),
            ],
          ),
        ),
        const VerticalDivider(width: 1),
        // Right panel: Cart + Payment
        SizedBox(
          width: 380,
          child: Column(
            children: [
              Expanded(child: _Cart()),
              const Divider(height: 1),
              _PaymentPanel(),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Client Selector ───────────────────────────────────────
class _ClientSelector extends StatefulWidget {
  @override
  State<_ClientSelector> createState() => _ClientSelectorState();
}

class _ClientSelectorState extends State<_ClientSelector> {
  List<Client> _clients = [];
  final _searchCtrl = TextEditingController();
  bool _showDropdown = false;
  final _repo = getIt<ClientsRepository>();

  @override
  void initState() {
    super.initState();
    _loadClients('');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadClients(String q) async {
    final clients = await _repo.getAll(search: q.isEmpty ? null : q);
    if (mounted) setState(() => _clients = clients);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SaleBloc, SaleState>(
      builder: (context, state) {
        final cs = Theme.of(context).colorScheme;
        return Container(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (state.selectedClient != null)
                // Selected client chip
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: cs.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.person, color: cs.primary, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    state.selectedClient!.fullName,
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: cs.onPrimaryContainer),
                                  ),
                                  if (state.selectedClient!.totalDebt > 0)
                                    Text(
                                      'Qarz: ${formatCurrency(state.selectedClient!.totalDebt)}',
                                      style: TextStyle(
                                          color: cs.error, fontSize: 12),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                context.read<SaleBloc>().add(SaleClearClient());
                                setState(() {
                                  _showDropdown = false;
                                  _searchCtrl.clear();
                                });
                              },
                              iconSize: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              else
                // Search field
                Column(
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Mijozni qidirish...',
                        prefixIcon: Icon(Icons.search),
                        isDense: true,
                      ),
                      onChanged: (v) {
                        _loadClients(v);
                        setState(() => _showDropdown = true);
                      },
                      onTap: () {
                        _loadClients('');
                        setState(() => _showDropdown = true);
                      },
                    ),
                    if (_showDropdown && _clients.isNotEmpty)
                      Container(
                        constraints: const BoxConstraints(maxHeight: 200),
                        decoration: BoxDecoration(
                          border: Border.all(color: cs.outline),
                          borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(4)),
                        ),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: _clients.length,
                          itemBuilder: (context, i) {
                            final c = _clients[i];
                            return ListTile(
                              dense: true,
                              title: Text(c.fullName),
                              subtitle:
                                  c.phone != null ? Text(c.phone!) : null,
                              trailing: c.totalDebt > 0
                                  ? Text(
                                      formatCurrency(c.totalDebt),
                                      style: TextStyle(
                                          color: cs.error, fontSize: 12),
                                    )
                                  : null,
                              onTap: () {
                                context
                                    .read<SaleBloc>()
                                    .add(SaleSelectClient(c));
                                setState(() {
                                  _showDropdown = false;
                                  _searchCtrl.clear();
                                });
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Service Picker ────────────────────────────────────────
class _ServicePicker extends StatefulWidget {
  @override
  State<_ServicePicker> createState() => _ServicePickerState();
}

class _ServicePickerState extends State<_ServicePicker> {
  List<Service> _services = [];
  List<Service> _filtered = [];
  final _searchCtrl = TextEditingController();
  final _repo = getIt<ServicesRepository>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final all = await _repo.getAll(activeOnly: true);
    if (mounted) setState(() => _services = _filtered = all);
  }

  void _filter(String q) {
    setState(() {
      _filtered = q.isEmpty
          ? _services
          : _services
              .where((s) => s.name.toLowerCase().contains(q.toLowerCase()))
              .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _searchCtrl,
            decoration: const InputDecoration(
              hintText: 'Xizmat qidirish...',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
            onChanged: _filter,
          ),
        ),
        Expanded(
          child: _filtered.isEmpty
              ? const Center(child: Text('Xizmat topilmadi'))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 200,
                    childAspectRatio: 1.6,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: _filtered.length,
                  itemBuilder: (context, i) {
                    final s = _filtered[i];
                    return _ServiceCard(service: s);
                  },
                ),
        ),
      ],
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final Service service;
  const _ServiceCard({required this.service});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showAddDialog(context),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    service.unitType == 'minute'
                        ? Icons.timer_outlined
                        : Icons.layers_outlined,
                    size: 20,
                    color: cs.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      service.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                formatCurrency(service.pricePerUnit),
                style: TextStyle(
                    color: cs.primary, fontWeight: FontWeight.bold),
              ),
              Text(
                '/ ${unitTypeLabel(service.unitType)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) =>
          _AddToCartDialog(service: service, bloc: context.read<SaleBloc>()),
    );
  }
}

class _AddToCartDialog extends StatefulWidget {
  final Service service;
  final SaleBloc bloc;
  const _AddToCartDialog({required this.service, required this.bloc});

  @override
  State<_AddToCartDialog> createState() => _AddToCartDialogState();
}

class _AddToCartDialogState extends State<_AddToCartDialog> {
  final _qtyCtrl = TextEditingController(text: '1');
  final _formKey = GlobalKey<FormState>();

  double get _qty => double.tryParse(_qtyCtrl.text) ?? 0;
  double get _total => _qty * widget.service.pricePerUnit;

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  void _add() {
    if (!_formKey.currentState!.validate()) return;
    widget.bloc.add(
        SaleAddItem(service: widget.service, quantity: _qty));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final label = unitTypeLabel(widget.service.unitType);
    return AlertDialog(
      title: Text(widget.service.name),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
                'Narx: ${formatCurrency(widget.service.pricePerUnit)} / $label'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _qtyCtrl,
              decoration: InputDecoration(
                  labelText: 'Miqdor ($label)',
                  suffixText: label),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))
              ],
              autofocus: true,
              onChanged: (_) => setState(() {}),
              onFieldSubmitted: (_) => _add(),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Majburiy';
                final n = double.tryParse(v);
                if (n == null || n <= 0) return 'Musbat son kiriting';
                return null;
              },
            ),
            const SizedBox(height: 12),
            Text(
              'Summa: ${formatCurrency(_total)}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Bekor')),
        FilledButton(onPressed: _add, child: const Text('Qo\'shish')),
      ],
    );
  }
}

// ─── Cart ──────────────────────────────────────────────────
class _Cart extends StatelessWidget {
  const _Cart();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SaleBloc, SaleState>(
      builder: (context, state) {
        if (state.items.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shopping_cart_outlined,
                    size: 48, color: Colors.grey),
                SizedBox(height: 8),
                Text('Savat bo\'sh', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Savat (${state.items.length})',
                      style: Theme.of(context).textTheme.titleSmall),
                  Text(formatCurrency(state.totalAmount),
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary)),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                itemCount: state.items.length,
                itemBuilder: (context, i) {
                  final item = state.items[i];
                  return _CartItemTile(item: item, index: i);
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CartItemTile extends StatefulWidget {
  final CartItem item;
  final int index;
  const _CartItemTile({required this.item, required this.index});

  @override
  State<_CartItemTile> createState() => _CartItemTileState();
}

class _CartItemTileState extends State<_CartItemTile> {
  late final _ctrl =
      TextEditingController(text: widget.item.quantity.toString());
  bool _editing = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _commitEdit() {
    final qty = double.tryParse(_ctrl.text) ?? 0;
    if (qty > 0) {
      context
          .read<SaleBloc>()
          .add(SaleUpdateItem(index: widget.index, quantity: qty));
    }
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.service.name,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis),
                  Text(
                    '${formatCurrency(item.service.pricePerUnit)} / ${unitTypeLabel(item.service.unitType)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Quantity
            _editing
                ? SizedBox(
                    width: 72,
                    child: TextField(
                      controller: _ctrl,
                      decoration: const InputDecoration(isDense: true),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      autofocus: true,
                      onSubmitted: (_) => _commitEdit(),
                      onTapOutside: (_) => _commitEdit(),
                    ),
                  )
                : GestureDetector(
                    onTap: () => setState(() => _editing = true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: cs.outline),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${item.quantity} ${unitTypeLabel(item.service.unitType)}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
            const SizedBox(width: 8),
            SizedBox(
              width: 88,
              child: Text(
                formatCurrency(item.subtotal),
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: cs.primary),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 16),
              onPressed: () => context
                  .read<SaleBloc>()
                  .add(SaleRemoveItem(widget.index)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Payment Panel ─────────────────────────────────────────
class _PaymentPanel extends StatefulWidget {
  const _PaymentPanel();

  @override
  State<_PaymentPanel> createState() => _PaymentPanelState();
}

class _PaymentPanelState extends State<_PaymentPanel> {
  final _cashCtrl = TextEditingController();
  final _cardCtrl = TextEditingController();
  final _debtCtrl = TextEditingController();
  final _discountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _cashCtrl.dispose();
    _cardCtrl.dispose();
    _debtCtrl.dispose();
    _discountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _updatePayment() {
    final cash = double.tryParse(_cashCtrl.text) ?? 0;
    final card = double.tryParse(_cardCtrl.text) ?? 0;
    final debt = double.tryParse(_debtCtrl.text) ?? 0;
    context.read<SaleBloc>().add(SaleUpdatePayment(
          cash: cash,
          card: card,
          debt: debt,
        ));
  }

  void _updateDiscount() {
    final discount = double.tryParse(_discountCtrl.text) ?? 0;
    final bloc = context.read<SaleBloc>();
    bloc.add(SaleUpdateDiscount(discount));
    // Sync cash field immediately if no card/debt
    if (bloc.state.cardAmount == 0 && bloc.state.debtAmount == 0) {
      final newCash = (bloc.state.subtotalAmount - discount).clamp(0.0, double.infinity);
      _cashCtrl.text = newCash > 0 ? newCash.toStringAsFixed(0) : '';
      bloc.add(SaleUpdatePayment(cash: newCash, card: 0, debt: 0));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SaleBloc, SaleState>(
      listenWhen: (p, c) =>
          c.items.isNotEmpty && p.cashAmount != c.cashAmount,
      listener: (context, state) {
        // Sync cash field whenever bloc changes it (autofill or discount)
        _cashCtrl.text =
            state.cashAmount > 0 ? state.cashAmount.toStringAsFixed(0) : '';
        _initialized = true;
      },
      builder: (context, state) {
        // Sync when bloc resets
        if (state.items.isEmpty && _initialized) {
          _initialized = false;
          _cashCtrl.clear();
          _cardCtrl.clear();
          _debtCtrl.clear();
          _discountCtrl.clear();
          _noteCtrl.clear();
        }

        final cs = Theme.of(context).colorScheme;
        final isOver = state.difference > 0.01;
        final isUnder = state.difference < -0.01;

        return Container(
          color: cs.surfaceContainerLow,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('To\'lov',
                      style: Theme.of(context).textTheme.titleSmall),
                  if (state.items.isNotEmpty)
                    SizedBox(
                      width: 140,
                      child: TextField(
                        controller: _discountCtrl,
                        decoration: InputDecoration(
                          labelText: 'Chegirma',
                          prefixIcon: Icon(Icons.discount_outlined,
                              size: 16, color: cs.tertiary),
                          labelStyle: TextStyle(color: cs.tertiary),
                          isDense: true,
                          suffixText: 'so\'m',
                          suffixStyle: const TextStyle(fontSize: 11),
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        onChanged: (_) => _updateDiscount(),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: _PaymentField(
                    controller: _cashCtrl,
                    label: 'Naqd',
                    icon: Icons.money,
                    onChanged: (_) => _updatePayment(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PaymentField(
                    controller: _cardCtrl,
                    label: 'Plastik',
                    icon: Icons.credit_card,
                    onChanged: (_) => _updatePayment(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PaymentField(
                    controller: _debtCtrl,
                    label: 'Nasiya',
                    icon: Icons.account_balance_wallet_outlined,
                    onChanged: (_) => _updatePayment(),
                    color: cs.error,
                  ),
                ),
              ]),
              if (state.items.isNotEmpty) ...[
                const SizedBox(height: 8),
                if (state.discountAmount > 0)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Narx: ${formatCurrency(state.subtotalAmount)}',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                      Text('− ${formatCurrency(state.discountAmount)}',
                          style: TextStyle(
                              fontSize: 12, color: cs.tertiary)),
                    ],
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Jami: ${formatCurrency(state.totalAmount)}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    if (isOver)
                      Text(
                          'Ortiqcha: ${formatCurrency(state.difference)}',
                          style: const TextStyle(color: Colors.orange))
                    else if (isUnder)
                      Text(
                          'Yetishmaydi: ${formatCurrency(-state.difference)}',
                          style: TextStyle(color: cs.error))
                    else if (state.totalPaid > 0)
                      const Text('✓ To\'liq',
                          style: TextStyle(color: Colors.green)),
                  ],
                ),
              ],  // end if items.isNotEmpty
              if (state.error != null) ...[
                const SizedBox(height: 6),
                Text(state.error!,
                    style: TextStyle(color: cs.error, fontSize: 12)),
              ],
              const SizedBox(height: 8),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                    labelText: 'Izoh (ixtiyoriy)',
                    isDense: true),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: state.canComplete && !state.isCompleting
                    ? () => _complete(context)
                    : null,
                icon: state.isCompleting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child:
                            CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check_circle_outline),
                label: const Text('YAKUNLASH'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _complete(BuildContext context) {
    final authBloc = context.read<AuthBloc>();
    final userId = (authBloc.state as AuthAuthenticated).user.id;
    context.read<SaleBloc>().add(SaleComplete(
          userId: userId,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        ));
    _cashCtrl.clear();
    _cardCtrl.clear();
    _debtCtrl.clear();
    _discountCtrl.clear();
    _noteCtrl.clear();
    _initialized = false;
  }
}

class _PaymentField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final ValueChanged<String>? onChanged;
  final Color? color;

  const _PaymentField({
    required this.controller,
    required this.label,
    required this.icon,
    this.onChanged,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18, color: color),
        labelStyle: color != null ? TextStyle(color: color) : null,
        isDense: true,
        suffixText: 'so\'m',
        suffixStyle: const TextStyle(fontSize: 11),
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: onChanged,
    );
  }
}
