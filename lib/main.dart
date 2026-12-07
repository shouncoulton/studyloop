import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Drift is the local cache, so Firestore's own cache is turned off.
  FirebaseFirestore.instance.settings =
      const Settings(persistenceEnabled: false);
  runApp(const ProviderScope(child: StudyLoopApp()));
}
