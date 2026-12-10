import 'package:flutter/material.dart';

import 'main.dart';
import 'models/app_flavor.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LineLandApp(flavor: AppFlavor.admin));
}
