import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/retry.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/config/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Env.isConfigured) {
    final httpClient = RetryClient(
      http.Client(),
      retries: 4,
      whenError: (error, _) {
        final text = error.toString();
        return text.contains('Failed host lookup') ||
            text.contains('No address associated with hostname') ||
            text.contains('SocketException');
      },
      delay: (retryCount) => Duration(milliseconds: 500 * (retryCount + 1)),
    );

    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
      httpClient: httpClient,
    );
  }

  runApp(const ProviderScope(child: BitacoraApp()));
}
