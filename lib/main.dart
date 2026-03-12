import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:pull_to_refersh/skelton.dart';
import 'package:rive/rive.dart' hide LinearGradient;

const kDefaultCannonTriggerOffset = 200.0;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
      ),
      home: const CannonPage(),
    );
  }
}

class CannonPage extends StatefulWidget {
  const CannonPage({super.key});

  @override
  State<CannonPage> createState() => _CannonPageState();
}

class _CannonPageState extends State<CannonPage> {
  int _count = 10;
  late EasyRefreshController _controller;

  @override
  void initState() {
    super.initState();
    _controller = EasyRefreshController(
      controlFinishRefresh: true,
      controlFinishLoad: true,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: EasyRefresh(
        controller: _controller,
        header: const CannonHeader(
          position: IndicatorPosition.locator,
          processedDuration: Duration(seconds: 4),
        ),
        onRefresh: () async {
          await Future.delayed(const Duration(seconds: 2));
          if (!mounted) return;

          setState(() {
            _count = 10;
          });

          _controller.finishRefresh();
          _controller.resetFooter();
        },
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              centerTitle: true,
              elevation: 4,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              flexibleSpace: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color.fromARGB(255, 2, 39, 90),
                      Color.fromARGB(255, 0, 177, 237),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
              title: const Text(
                'Pull to Refresh Cannon',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: Colors.white,
                ),
              ),
            ),
            const HeaderLocator.sliver(),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => const SkeletonItem(),
                childCount: _count,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CannonHeader extends Header {
  const CannonHeader({
    super.clamping = false,
    super.triggerOffset = kDefaultCannonTriggerOffset,
    super.position = IndicatorPosition.above,
    super.processedDuration = Duration.zero,
  });

  @override
  Widget build(BuildContext context, IndicatorState state) {
    return _CannonIndicator(state: state);
  }
}

class _CannonIndicator extends StatefulWidget {
  final IndicatorState state;

  const _CannonIndicator({Key? key, required this.state}) : super(key: key);

  @override
  State<_CannonIndicator> createState() => _CannonIndicatorState();
}

class _CannonIndicatorState extends State<_CannonIndicator> {
  double get _offset => widget.state.offset;
  double get _triggerOffset => widget.state.actualTriggerOffset;
  IndicatorMode get _mode => widget.state.mode;

  StateMachineController? _smController;
  SMINumber? _pull;
  SMITrigger? _advance;

  RiveFile? _riveFile;
  Artboard? _artboard;
  bool _riveLoaded = false;

  // ✅ Controls visibility — we hide IMMEDIATELY on done, show only when ready
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _loadRiveFile();
    widget.state.notifier.addModeChangeListener(_onModeChange);
  }

  @override
  void dispose() {
    widget.state.notifier.removeModeChangeListener(_onModeChange);
    _smController?.dispose();
    super.dispose();
  }

  Future<void> _loadRiveFile() async {
    final riveFile = await RiveFile.asset('assets/cartoon-cannon.riv');
    if (!mounted) return;
    _riveFile = riveFile;
    _instanceArtboard(showAfter: true);
  }

  /// Instances a fresh artboard.
  /// [showAfter] = true means make it visible right away (first load).
  /// [showAfter] = false means keep hidden until next drag (post-refresh reset).
  void _instanceArtboard({bool showAfter = false}) {
    if (_riveFile == null) return;

    _smController?.dispose();
    _smController = null;
    _pull = null;
    _advance = null;

    final artboard = _riveFile!.mainArtboard.instance();
    final controller = StateMachineController.fromArtboard(
      artboard,
      'Pull to Refresh Cannon',
    );

    if (controller == null) {
      debugPrint('❌ State machine not found');
      return;
    }

    artboard.addController(controller);
    controller.isActive = false; // Paused until user pulls

    _smController = controller;
    _pull = controller.findInput<double>('Pull') as SMINumber?;
    _advance = controller.findInput<bool>('Advance') as SMITrigger?;

    if (mounted) {
      setState(() {
        _artboard = artboard;
        _riveLoaded = true;
        _visible = showAfter; // ✅ Only show immediately on first load
      });
    }
  }

  void _onModeChange(IndicatorMode mode, double offset) {
    switch (mode) {
      case IndicatorMode.drag:
        // ✅ Show the fresh artboard now that user is pulling
        _smController?.isActive = true;
        if (mounted) setState(() => _visible = true);
        break;

      case IndicatorMode.ready:
        _advance?.fire();
        break;

      case IndicatorMode.processed:
        _advance?.fire();
        break;

      case IndicatorMode.done:
        // ✅ IMMEDIATELY hide — no gap, no frozen frame visible during collapse
        if (mounted) setState(() => _visible = false);

        // ✅ Wait two frames before re-instancing so the hide has painted first
        SchedulerBinding.instance.addPostFrameCallback((_) {
          SchedulerBinding.instance.addPostFrameCallback((_) {
            if (mounted) _instanceArtboard(showAfter: false);
          });
        });
        break;

      case IndicatorMode.inactive:
        _smController?.isActive = false;
        _pull?.value = 0;
        break;

      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_mode == IndicatorMode.drag || _mode == IndicatorMode.armed) {
      final percent = (_offset / _triggerOffset).clamp(0.0, 1.0) * 100;
      _pull?.value = percent;
    }

    return SizedBox(
      width: double.infinity,
      height: _offset,
      child: _riveLoaded && _artboard != null && _visible && _offset > 0
          ? Rive(artboard: _artboard!, fit: BoxFit.cover)
          : const SizedBox.shrink(),
    );
  }
}
