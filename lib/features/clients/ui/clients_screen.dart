import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/clients_bloc.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/formatters.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ClientsBloc, ClientsState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Mijozlar'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Ism yoki telefon qidirish...',
                          prefixIcon: Icon(Icons.search),
                          isDense: true,
                        ),
                        onChanged: (v) => context
                            .read<ClientsBloc>()
                            .add(ClientsLoad(search: v)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: () => _showForm(context, null),
                      icon: const Icon(Icons.person_add),
                      label: const Text('Qo\'shish'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: switch (state) {
            ClientsLoading() =>
              const Center(child: CircularProgressIndicator()),
            ClientsError(:final message) => Center(
                child: Text('Xatolik: $message',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.error))),
            ClientsLoaded(:final clients) => clients.isEmpty
                ? const Center(child: Text('Mijozlar topilmadi'))
                : _ClientsTable(clients: clients),
            _ => const SizedBox.shrink(),
          },
        );
      },
    );
  }

  void _showForm(BuildContext context, Client? client) {
    showDialog(
      context: context,
      builder: (_) => _ClientFormDialog(
        client: client,
        bloc: context.read<ClientsBloc>(),
      ),
    );
  }
}

class _ClientsTable extends StatelessWidget {
  final List<Client> clients;
  const _ClientsTable({required this.clients});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Ism')),
            DataColumn(label: Text('Telefon')),
            DataColumn(label: Text('Qarz'), numeric: true),
            DataColumn(label: Text('Sana')),
            DataColumn(label: Text('')),
          ],
          rows: clients.map((c) {
            return DataRow(cells: [
              DataCell(Text(c.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w500))),
              DataCell(Text(c.phone ?? '—')),
              DataCell(
                c.totalDebt > 0
                    ? Text(formatCurrency(c.totalDebt),
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.w600))
                    : const Text('—'),
              ),
              DataCell(Text(formatDate(c.createdAt))),
              DataCell(Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (c.totalDebt > 0)
                    TextButton.icon(
                      icon: const Icon(Icons.payments, size: 16),
                      label: const Text('To\'lash'),
                      onPressed: () => _showPayDebt(context, c),
                    ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => _ClientFormDialog(
                            client: c, bloc: context.read<ClientsBloc>()),
                      );
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline,
                        size: 18,
                        color: Theme.of(context).colorScheme.error),
                    onPressed: () => _confirmDelete(context, c),
                  ),
                ],
              )),
            ]);
          }).toList(),
        ),
      ),
    );
  }

  void _showPayDebt(BuildContext context, Client c) {
    showDialog(
      context: context,
      builder: (_) =>
          _PayDebtDialog(client: c, bloc: context.read<ClientsBloc>()),
    );
  }

  void _confirmDelete(BuildContext context, Client c) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('O\'chirish'),
        content: Text('"${c.fullName}" mijozni o\'chirasizmi?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Bekor')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () {
              context.read<ClientsBloc>().add(ClientsDelete(c.id));
              Navigator.pop(context);
            },
            child: const Text('O\'chirish'),
          ),
        ],
      ),
    );
  }
}

class _ClientFormDialog extends StatefulWidget {
  final Client? client;
  final ClientsBloc bloc;
  const _ClientFormDialog({this.client, required this.bloc});

  @override
  State<_ClientFormDialog> createState() => _ClientFormDialogState();
}

class _ClientFormDialogState extends State<_ClientFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl =
      TextEditingController(text: widget.client?.fullName);
  late final _phoneCtrl =
      TextEditingController(text: widget.client?.phone ?? '');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final phone =
        _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim();
    if (widget.client == null) {
      widget.bloc.add(
          ClientsAdd(fullName: _nameCtrl.text.trim(), phone: phone));
    } else {
      widget.bloc.add(ClientsUpdate(
          client: widget.client!,
          fullName: _nameCtrl.text.trim(),
          phone: phone));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.client == null ? 'Yangi mijoz' : 'Mijozni tahrirlash'),
      content: SizedBox(
        width: 320,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'To\'liq ism'),
                autofocus: true,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Majburiy' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                decoration: const InputDecoration(
                    labelText: 'Telefon', hintText: '+998 90 000 00 00'),
                keyboardType: TextInputType.phone,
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

class _PayDebtDialog extends StatefulWidget {
  final Client client;
  final ClientsBloc bloc;
  const _PayDebtDialog({required this.client, required this.bloc});

  @override
  State<_PayDebtDialog> createState() => _PayDebtDialogState();
}

class _PayDebtDialogState extends State<_PayDebtDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  String _method = 'cash';

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.parse(_amountCtrl.text.trim());
    widget.bloc.add(ClientPayDebt(
      clientId: widget.client.id,
      amount: amount,
      paymentMethod: _method,
    ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.client.fullName} — qarz to\'lash'),
      content: SizedBox(
        width: 320,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                  'Joriy qarz: ${formatCurrency(widget.client.totalDebt)}',
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountCtrl,
                decoration:
                    const InputDecoration(labelText: 'To\'lov miqdori', suffixText: 'so\'m'),
                keyboardType: TextInputType.number,
                autofocus: true,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Majburiy';
                  final amt = double.tryParse(v.trim());
                  if (amt == null || amt <= 0) return 'Noto\'g\'ri miqdor';
                  if (amt > widget.client.totalDebt) {
                    return 'Qarzdan oshib ketadi';
                  }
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
