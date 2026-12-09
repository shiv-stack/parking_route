import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/theme/app_theme.dart';
import 'data/repositories/parking_repository.dart';
import 'data/services/device_status_service.dart';
import 'presentation/blocs/device_status/device_status_cubit.dart';
import 'presentation/blocs/parking/parking_bloc.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/widgets/device_status_monitor.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const ParkLocatorApp());
}

class ParkLocatorApp extends StatelessWidget {
  final ParkingRepository? parkingRepository;
  final DeviceStatusService? deviceStatusService;

  const ParkLocatorApp({
    super.key,
    this.parkingRepository,
    this.deviceStatusService,
  });

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider(
      create: (_) => parkingRepository ?? ParkingRepository(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (ctx) => ParkingBloc(
              repository: ctx.read<ParkingRepository>(),
            ),
          ),
          BlocProvider(
            create: (_) => DeviceStatusCubit(
              service: deviceStatusService,
            ),
          ),
        ],
        child: MaterialApp(
          title: 'ParkRoute',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: const DeviceStatusMonitor(
            child: HomeScreen(),
          ),
        ),
      ),
    );
  }
}
