import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/services_bloc.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/formatters.dart';

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ServicesBloc, ServicesState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Xizmatlar'),
            actions: [
              FilledButton.icon(
                onPressed: () => _showForm(context, null),
                icon: const Icon(Icons.add),
                label: const Text('Qo\'shish'),
              ),
              const SizedBox(width: 16),
            ],
          ),
          body: switch (state) {
            ServicesLoading() => const Center(child: CircularProgressIndicator()),
            ServicesError(:final message) => Center(
                child: Text('Xatolik: $message',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.error))),
            ServicesLoaded(:final services) =>
              services.isEmpty
                  ? const Center(child: Text('Hali xizmat qo\'shilmagan'))
                  : _ServicesList(services: services),
            _ => const SizedBox.shrink(),
          },
        );
      },
    );
  }

  void _showForm(BuildContext context, Service? service) {
    showDialog(
      context: context,
      builder: (_) => _ServiceFormDialog(
        service: service,
        bloc: context.read<ServicesBloc>(),
      ),
    );
  }
}

class _ServicesList extends StatelessWidget {
  final List<Service> services;
  const _ServicesList({required this.services});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: services.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final s = services[i];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              child: Icon(
                  s.unitType == 'minute' ? Icons.timer : Icons.layers),
            ),
            title: Text(s.name,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
                '${formatCurrency(s.pricePerUnit)} / ${unitTypeLabel(s.unitType)}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!s.isActive)
                  const Chip(label: Text('Nofaol'), padding: EdgeInsets.zero),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => _ServiceFormDialog(
                        service: s,
                        bloc: context.read<ServicesBloc>(),
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline,
                      color: Theme.of(context).colorScheme.error),
                  onPressed: () => _confirmDelete(context, s),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, Service s) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('O\'chirish'),
        content: Text('"${s.name}" xizmatini o\'chirasizmi?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Bekor')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () {
              context.read<ServicesBloc>().add(ServicesDelete(s.id));
              Navigator.pop(context);
            },
            child: const Text('O\'chirish'),
          ),
        ],
      ),
    );
  }
}

class _ServiceFormDialog extends StatefulWidget {
  final Service? service;
  final ServicesBloc bloc;
  const _ServiceFormDialog({this.service, required this.bloc});

  @override
  State<_ServiceFormDialog> createState() => _ServiceFormDialogState();
}

class _ServiceFormDialogState extends State<_ServiceFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl = TextEditingController(text: widget.service?.name);
  late final _priceCtrl = TextEditingController(
      text: widget.service?.pricePerUnit.toStringAsFixed(0) ?? '');
  late String _unitType = widget.service?.unitType ?? 'minute';
  late bool _isActive = widget.service?.isActive ?? true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
    if (widget.service == null) {
      widget.bloc.add(ServicesAdd(
        name: _nameCtrl.text.trim(),
        unitType: _unitType,
        pricePerUnit: price,
      ));
    } else {
      widget.bloc.add(ServicesUpdate(
        service: widget.service!,
        name: _nameCtrl.text.trim(),
        unitType: _unitType,
        pricePerUnit: price,
        isActive: _isActive,
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.service != null;
    return AlertDialog(
      title: Text(isEdit ? 'Xizmatni tahrirlash' : 'Yangi xizmat'),
      content: SizedBox(
        width: 360,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Xizmat nomi'),
                autofocus: true,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Majburiy' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _unitType,
                decoration: const InputDecoration(labelText: 'Birlik turi'),
                items: const [
                  DropdownMenuItem(value: 'minute', child: Text('Daqiqa')),
                  DropdownMenuItem(value: 'sheet', child: Text('Dona/Doska')),
                ],
                onChanged: (v) => setState(() => _unitType = v!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceCtrl,
                decoration:
                    const InputDecoration(labelText: 'Narx (so\'mda)', suffixText: 'so\'m'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Majburiy';
                  if (double.tryParse(v.trim()) == null) return 'Son kiriting';
                  return null;
                },
              ),
              if (isEdit) ...[
                const SizedBox(height: 12),
                CheckboxListTile(
                  title: const Text('Faol'),
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v!),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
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
