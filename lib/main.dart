import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:snap_quest/Provider/ProfileProvider.dart';
import 'package:snap_quest/Screens/Credentials/SignInScreen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'Provider/SignInProvider.dart';
import 'Provider/SignUpProvider.dart';
import 'HomeScreen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://gmfhiawwcbndjfoceude.supabase.co',
    anonKey: 'sb_publishable_FaSwHNVIXqeQb6QqFIIMtg_qNR6VmMp',
  );
  runApp(MyApp());
}


class MyApp extends StatelessWidget {

  final currentUser = Supabase.instance.client.auth.currentUser;

   MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SignInProvider()),
        ChangeNotifierProvider(create: (_) => SignUpProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
      ],
      child: CupertinoApp(
        debugShowCheckedModeBanner: false,
        theme: CupertinoThemeData(

        ),
        localizationsDelegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
          DefaultCupertinoLocalizations.delegate,
        ],
        home: currentUser != null ? HomeScreen() : SignInScreen(),
      ),
    );
  }
}

