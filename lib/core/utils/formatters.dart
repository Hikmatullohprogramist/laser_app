import 'package:intl/intl.dart';

final _currencyFmt = NumberFormat('#,##0', 'uz_UZ');
final _dateFmt = DateFormat('dd.MM.yyyy');
final _dateTimeFmt = DateFormat('dd.MM.yyyy HH:mm');

String formatCurrency(double amount) => '${_currencyFmt.format(amount)} so\'m';

String formatDate(DateTime date) => _dateFmt.format(date);

String formatDateTime(DateTime date) => _dateTimeFmt.format(date);

String unitTypeLabel(String unitType) =>
    unitType == 'minute' ? 'daqiqa' : 'dona';

String roleLabel(String role) => role == 'admin' ? 'Admin' : 'Kassir';
