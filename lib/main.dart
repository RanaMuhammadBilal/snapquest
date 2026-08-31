import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:snap_quest/Provider/PostProvider.dart';
import 'package:snap_quest/Provider/ProfileProvider.dart';
import 'package:snap_quest/Provider/SearchProvider.dart';
import 'package:snap_quest/Provider/ThemeProvider.dart';
import 'package:snap_quest/Screens/Credentials/SignInScreen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'Provider/NotificationProvider.dart';
import 'Provider/SignInProvider.dart';
import 'Provider/SignUpProvider.dart';
import 'HomeScreen.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await dotenv.load(fileName: ".env");
  final String _baseUrl = dotenv.get('SUPABASE_URL',);
  final String _anonKey = dotenv.get('ANON_KEY',);
  await Supabase.initialize(
    url: _baseUrl,
    anonKey: _anonKey,
  );
  runApp(
    RestartWidget(
      child: MyApp(),
    ),
  );
}


class MyApp extends StatelessWidget {
   MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = Supabase.instance.client.auth.currentUser;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SignInProvider()),
        ChangeNotifierProvider(create: (_) => SignUpProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => SearchProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => PostProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return CupertinoApp(
            debugShowCheckedModeBanner: false,

            //  THE FIX IS RIGHT HERE: Use the new pure Cupertino getter!
            theme: themeProvider.getCupertinoTheme(context),

            localizationsDelegates: const [
              DefaultMaterialLocalizations.delegate,
              DefaultWidgetsLocalizations.delegate,
              DefaultCupertinoLocalizations.delegate,
            ],
            home: currentUser != null ? HomeScreen() : SignInScreen(),
          );
        },
      ),
    );
  }
}

class RestartWidget extends StatefulWidget {
  final Widget child;
  const RestartWidget({super.key, required this.child});

  static void restartApp(BuildContext context) {
    // ️ FIX: Find the state and call restart
    context.findAncestorStateOfType<_RestartWidgetState>()?.restart();
  }

  @override
  State<RestartWidget> createState() => _RestartWidgetState();
}

class _RestartWidgetState extends State<RestartWidget> {
  Key key = UniqueKey();

  void restart() {
    setState(() {
      key = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: key,
      child: widget.child,
    );
  }
}
