import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'AIzaSyCT4YPv8fPrel57orbqKflo_WUG_apaEwc',
        appId: '1:943074147045:android:99f2a4d65febb114cab20c',
        messagingSenderId: '943074147045',
        projectId: 'dejavu-94bc5',
        storageBucket: 'dejavu-94bc5.firebasestorage.app',
      ),
    );
    runApp(const DeJavuApp());
  } catch (error, stackTrace) {
    debugPrint('De~javu Firebase startup failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(FirebaseStartupFailure(
      message: error.toString(),
      onRetry: main,
    ));
  }
}

class FirebaseStartupFailure extends StatelessWidget {
  const FirebaseStartupFailure({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xff1746b8),
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xff081735),
          useMaterial3: true,
        ),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt_rounded,
                        size: 72, color: Color(0xff13c6d8)),
                    const SizedBox(height: 16),
                    const Text('De~javu could not connect',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    const Text(
                      'The app started, but its secure services did not initialize. Check your internet connection and try again.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    SelectableText(message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.orangeAccent, fontSize: 12)),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class DeJavuApp extends StatelessWidget {
  const DeJavuApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'De~javu',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xff123c85),
            brightness: Brightness.dark,
          ).copyWith(
            primary: const Color(0xff42d8ff),
            secondary: const Color(0xff9a82ff),
            surface: const Color(0xff102342),
            error: const Color(0xffff6b75),
          ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xff081735),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xff102342),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
          scaffoldBackgroundColor: const Color(0xff081735),
          useMaterial3: true,
        ),
        home: const DeJavuSplash(),
      );
}

class DeJavuSplash extends StatefulWidget {
  const DeJavuSplash({super.key});
  @override
  State<DeJavuSplash> createState() => _DeJavuSplashState();
}

class _DeJavuSplashState extends State<DeJavuSplash> with TickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 2300),
  )..forward();
  bool _entered = false;
  static const _phrases = [
    'Hae Wanimoo', 'Hello Benson', 'Hey there!', 'Habari 👋',
    'Good morning', 'Sasa?', 'Hi friend', 'Karibu De~javu',
    'You there?', 'Hello!', 'How are you?', 'Talk to me',
  ];
  static const _colors = [
    Color(0xff42d8ff), Color(0xff7c83ff), Color(0xff35e0c1),
    Color(0xffb77aff), Color(0xff69aaff), Color(0xffff83c8),
    Color(0xff4ce6ef), Color(0xffa0a8ff), Color(0xff5bc8ff),
    Color(0xff8ce6d0), Color(0xffd19aff), Color(0xff74baff),
  ];
  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _entered = true);
      }
    });
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (_entered) return const AuthGate();
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: const Color(0xff081735),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = Curves.easeInOutCubic.transform(_controller.value);
          return Stack(children: [
            Positioned.fill(child: DecoratedBox(
              decoration: BoxDecoration(gradient: RadialGradient(
                center: Alignment.center, radius: 0.95,
                colors: [const Color(0xff163f92).withValues(alpha: .45), const Color(0xff081735)],
              )),
            )),
            ...List.generate(_phrases.length, (i) {
              final starts = [
                Offset(-.15, .18), Offset(1.05, .25), Offset(.45, - .12),
                Offset(.1, 1.1), Offset(1.1, .8), Offset(-.1, .7),
                Offset(.85, -.1), Offset(.25, -.1), Offset(1.1, .55),
                Offset(-.15, .4), Offset(.7, 1.1), Offset(.5, -.1),
              ];
              final s=starts[i];
              final start=Offset(s.dx*size.width,s.dy*size.height);
              final center=Offset(size.width*.5,size.height*.48);
              final pos=Offset.lerp(start,center,t)!;
              final scale=(1-t*.45);
              return Positioned(
                left: pos.dx-62*scale, top: pos.dy-25*scale,
                child: Opacity(opacity: (1-t*.65).clamp(0.0,1.0),
                  child: Transform.scale(scale: scale, child: Container(
                    constraints: const BoxConstraints(maxWidth: 140),
                    padding: const EdgeInsets.symmetric(horizontal: 13,vertical: 9),
                    decoration: BoxDecoration(color: _colors[i].withValues(alpha: .17),
                      border: Border.all(color: _colors[i].withValues(alpha: .8)),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [BoxShadow(color: _colors[i].withValues(alpha: .16),blurRadius: 18)],
                    ),
                    child: Text(_phrases[i],textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white,fontWeight: FontWeight.w600,fontSize: 13*scale)),
                  )),
                ),
              );
            }),
            Positioned(left: 0,right: 0,top: size.height*.42,
              child: Opacity(opacity: t.clamp(0.0,1.0),child: Transform.scale(scale:.75+t*.25,
                child: Column(mainAxisSize: MainAxisSize.min,children: [
                  Container(width: 76,height:76,decoration: BoxDecoration(
                    gradient: const LinearGradient(colors:[Color(0xff24c9ff),Color(0xff5878ff),Color(0xffb45cff)]),
                    borderRadius: BorderRadius.circular(25),
                    boxShadow:[BoxShadow(color:Color(0xff41caff).withValues(alpha: .35),blurRadius:30)],
                  ),child: const Icon(Icons.bolt_rounded,color:Colors.white,size:50)),
                  const SizedBox(height:16),
                  const Text('De~javu',style:TextStyle(fontSize:30,fontWeight:FontWeight.bold,color:Colors.white,letterSpacing:.4)),
                  const SizedBox(height:6),
                  const Text('Every conversation begins here',style:TextStyle(color:Color(0xffb9d5ff),fontSize:13)),
                ]),
              )),
            ),
          ]);
        },
      ),
    );
  }
}
