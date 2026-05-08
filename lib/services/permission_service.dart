import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  /// Request all needed permissions for the app
  static Future<bool> requestAllPermissions() async {
    final smsStatus = await Permission.sms.request();
    final phoneStatus = await Permission.phone.request();

    // On Android, READ_CALL_LOG is under the phone group
    // We also try to request manage external storage for SMS reading on some devices
    await Permission.manageExternalStorage.request();

    return (smsStatus.isGranted || smsStatus.isLimited) &&
           (phoneStatus.isGranted || phoneStatus.isLimited);
  }

  /// Check if SMS permission is granted
  static Future<bool> hasSmsPermission() async {
    return await Permission.sms.status.isGranted ||
           await Permission.sms.status.isLimited;
  }

  /// Check if phone/call log permission is granted
  static Future<bool> hasPhonePermission() async {
    return await Permission.phone.status.isGranted ||
           await Permission.phone.status.isLimited;
  }

  /// Check if all permissions are granted
  static Future<bool> hasAllPermissions() async {
    final sms = await hasSmsPermission();
    final phone = await hasPhonePermission();
    return sms && phone;
  }

  /// Open app settings
  static Future<void> openSettings() async {
    await openAppSettings();
  }
}