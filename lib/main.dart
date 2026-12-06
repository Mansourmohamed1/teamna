<<<<<<< HEAD
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/di/service_locator.dart';
=======
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/di/injection.dart';
>>>>>>> Main-Dev
import 'package:t2mna/firebase_options.dart';
import 'package:t2mna/teamna_app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await configureDependencies();

  await ScreenUtil.ensureScreenSize();
<<<<<<< HEAD
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initServiceLocator();
=======

  await FirebaseAuth.instance.signInAnonymously();

>>>>>>> Main-Dev
  runApp(const TeamnaApp());
}
