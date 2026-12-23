
import 'package:hive_flutter/hive_flutter.dart';

class HiveService {
  static const String boxName = 'findit_box';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(boxName);
  }

  static Future<void> saveDemoData() async {
    final box = Hive.box(boxName);

    await box.put('username', 'FindIT User');
    await box.put('app_name', 'FindIT');
    await box.put('theme', 'Light');
  }

  static String getDemoData() {
    final box = Hive.box(boxName);

    return box.get('username', defaultValue: 'No data') as String;
  }
}
