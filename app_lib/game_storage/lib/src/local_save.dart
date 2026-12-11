import 'package:shared_preferences/shared_preferences.dart';

const saveKey = 'jinyong_world.save.v1';

Future<String?> readLocalSave() => SharedPreferencesAsync().getString(saveKey);

Future<void> writeLocalSave(String value) =>
    SharedPreferencesAsync().setString(saveKey, value);
