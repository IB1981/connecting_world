import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/annonce_detail_screen.dart';
import 'screens/home_screen.dart';
import 'web_landing_page.dart';

// Configuration des routes de navigation
final GoRouter _router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) {
        // Redirection conditionnelle Web / Mobile
        return kIsWeb ? const WebLandingPage() : const HomeScreen();
      },
    ),
    GoRoute(
      path: '/details/:id',
      builder: (context, state) {
        // Récupération de l'ID dynamique passé dans l'URL (ex: /details/123)
        final id = state.pathParameters['id'];
        final extraAnnonce = state.extra as Map<String, dynamic>?;
        return AnnonceDetailScreen(annonceId: id, annonce: extraAnnonce);
      },
    ),
  ],
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Suppression du '#' dans les URLs web (ex: www.connectingworld.ci/details/123)
  usePathUrlStrategy();

  // Chargement sécurisé des variables d'environnement (.env)
  await dotenv.load(fileName: ".env", isOptional: true);

  // Initialisation de Supabase
  await Supabase.initialize(
    url:
        dotenv.env['SUPABASE_URL'] ??
        'https://spzyfljpuolcdkljnbsq.supabase.co',
    anonKey:
        dotenv.env['SUPABASE_ANON_KEY'] ??
        'sb_publishable_JxE5Mqjh18UE9WBvRIZb1g_P-v8xfnI',
  );

  runApp(const ConnectingWorldApp());
}

class ConnectingWorldApp extends StatelessWidget {
  const ConnectingWorldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Connecting World',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.orange, useMaterial3: true),
      routerConfig: _router,
    );
  }
}
