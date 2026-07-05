import 'alert_model.dart';

class AlertWithContact {
  final Alert alert;
  final String contactName;
  final String contactProfilePic;

  const AlertWithContact({
    required this.alert,
    required this.contactName,
    required this.contactProfilePic,
  });
}