import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/users_bloc.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/formatters.dart';

class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UsersBloc, UsersState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Foydalanuvchilar'),
            actions: [
              FilledButton.icon(
                onPressed: () => _showForm(context, null),
                icon: const Icon(Icons.person_add),
                label: const Text('Qo\'shish'),
              ),
              const SizedBox(width: 16),
            ],
          ),
          body: switch (state) {
            UsersLoading() => const Center(child: CircularProgressIndicator()),
            UsersError(:final message) => Center(
                child: Text('Xatolik: $message',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.error))),
            UsersLoaded(:final users) => users.isEmpty
                ? const Center(child: Text('Foydalanuvchi yo\'q'))
                : _UsersList(users: users),
            _ => const SizedBox.shrink(),
          },
        );
      },
    );
  }

  void _showForm(BuildContext context, User? user) {
    showDialog(
      context: context,
      builder: (_) =>
          _UserFormDialog(user: user, bloc: context.read<UsersBloc>()),
    );
  }
}

class _UsersList extends StatelessWidget {
  final List<User> users;
  const _UsersList({required this.users});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Ism')),
            DataColumn(label: Text('Login')),
            DataColumn(label: Text('Rol')),
            DataColumn(label: Text('Holat')),
            DataColumn(label: Text('')),
          ],
          rows: users.map((u) {
            return DataRow(cells: [
              DataCell(Text(u.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w500))),
              DataCell(Text(u.username)),
              DataCell(Chip(
                label: Text(roleLabel(u.role)),
                backgroundColor: u.role == 'admin'
                    ? Colors.blue.shade100
                    : Colors.grey.shade200,
              )),
              DataCell(Switch(
                value: u.isActive,
                onChanged: (v) => context
                    .read<UsersBloc>()
                    .add(UsersSetActive(userId: u.id, isActive: v)),
              )),
              DataCell(Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => _UserFormDialog(
                            user: u, bloc: context.read<UsersBloc>()),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.lock_reset, size: 18),
                    onPressed: () => _showChangePassword(context, u),
                  ),
                ],
              )),
            ]);
          }).toList(),
        ),
      ),
    );
  }

  void _showChangePassword(BuildContext context, User user) {
    showDialog(
      context: context,
      builder: (_) => _ChangePasswordDialog(
          user: user, bloc: context.read<UsersBloc>()),
    );
  }
}

class _UserFormDialog extends StatefulWidget {
  final User? user;
  final UsersBloc bloc;
  const _UserFormDialog({this.user, required this.bloc});

  @override
  State<_UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<_UserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl =
      TextEditingController(text: widget.user?.fullName);
  late final _usernameCtrl =
      TextEditingController(text: widget.user?.username);
  final _passwordCtrl = TextEditingController();
  late String _role = widget.user?.role ?? 'cashier';
  late bool _isActive = widget.user?.isActive ?? true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (widget.user == null) {
      widget.bloc.add(UsersAdd(
        fullName: _nameCtrl.text.trim(),
        username: _usernameCtrl.text.trim(),
        password: _passwordCtrl.text,
        role: _role,
      ));
    } else {
      widget.bloc.add(UsersUpdate(
        user: widget.user!,
        fullName: _nameCtrl.text.trim(),
        role: _role,
        isActive: _isActive,
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.user != null;
    return AlertDialog(
      title: Text(isEdit
          ? 'Foydalanuvchini tahrirlash'
          : 'Yangi foydalanuvchi'),
      content: SizedBox(
        width: 360,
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
              if (!isEdit) ...[
                TextFormField(
                  controller: _usernameCtrl,
                  decoration: const InputDecoration(labelText: 'Login'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Majburiy' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordCtrl,
                  decoration: const InputDecoration(labelText: 'Parol'),
                  obscureText: true,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Majburiy';
                    if (v.length < 4) return 'Minimum 4 ta belgi';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
              ],
              DropdownButtonFormField<String>(
                value: _role,
                decoration: const InputDecoration(labelText: 'Rol'),
                items: const [
                  DropdownMenuItem(value: 'admin', child: Text('Admin')),
                  DropdownMenuItem(
                      value: 'cashier', child: Text('Kassir')),
                ],
                onChanged: (v) => setState(() => _role = v!),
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

class _ChangePasswordDialog extends StatefulWidget {
  final User user;
  final UsersBloc bloc;
  const _ChangePasswordDialog({required this.user, required this.bloc});

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    widget.bloc.add(UsersChangePassword(
        userId: widget.user.id, newPassword: _ctrl.text));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.user.fullName} — parol o\'zgartirish'),
      content: SizedBox(
        width: 300,
        child: Form(
          key: _formKey,
          child: TextFormField(
            controller: _ctrl,
            decoration: const InputDecoration(labelText: 'Yangi parol'),
            obscureText: true,
            autofocus: true,
            validator: (v) {
              if (v == null || v.isEmpty) return 'Majburiy';
              if (v.length < 4) return 'Minimum 4 ta belgi';
              return null;
            },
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
