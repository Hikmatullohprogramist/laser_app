import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class BackupService {
  static final _dateFmt = DateFormat('yyyy-MM-dd');

  static Future<void> runDailyBackupIfNeeded() async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final dbFile = File(p.join(docsDir.path, 'laser_app', 'laser_app.db'));
      if (!dbFile.existsSync()) return;

      final backupDir = Directory(p.join(docsDir.path, 'laser_app', 'backups'));
      await backupDir.create(recursive: true);

      final today = _dateFmt.format(DateTime.now());
      final backupFile = File(p.join(backupDir.path, 'backup_$today.zip'));

      if (backupFile.existsSync()) return; // already backed up today

      final encoder = ZipFileEncoder();
      encoder.create(backupFile.path);
      encoder.addFile(dbFile);
      encoder.close();

      // Keep only last 30 backups
      final backups = backupDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.zip'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      if (backups.length > 30) {
        for (final old in backups.take(backups.length - 30)) {
          await old.delete();
        }
      }
    } catch (_) {
      // Backup failure should never crash the app
    }
  }
}
