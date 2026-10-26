import 'package:flutter/material.dart';

import 'locator.dart';
import 'resources/R.dart';
import 'services/push/push_service.dart';
import 'services/routing/navigationService.dart';
import 'services/routing/placement_routes.dart';
import 'services/auth/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // TODO: Look for more consistent method that prevent race condition when phone is sleeping
  await AuthService().initState();
  setupLocator();
  await locator<PushService>().initialise();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: locator<NavigationService>().navigatorKey,
      theme: Theme.of(context).copyWith(
        primaryColor: R.primaryCol,
        appBarTheme: AppBarTheme(
          backgroundColor: R.primaryCol, 
          foregroundColor: Colors.white,
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: R.primaryCol,
          foregroundColor: Colors.white,
        ),
        radioTheme: RadioThemeData(
          fillColor: WidgetStateColor.resolveWith((states) => R.textColSecondary),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: R.textColSecondary
          )
        )
      ),
      title: 'Placement',
      initialRoute: '/',
      onGenerateRoute: RouteGeneratorPlacement.getRoutes,
      debugShowCheckedModeBanner: false,
    );
  }
}
