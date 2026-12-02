import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class _Q {
  final String label, url;
  _Q(this.label, this.url);
}

class PlayerPage extends StatefulWidget {
  final String title, url;
  const PlayerPage({super.key, required this.title, required this.url});
  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  VideoPlayerController? _c;
  String? _err, _curQ;
  bool _show = true, _busy = true, _lastLand = false;
  List<_Q> _qs = [];
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _open(widget.url);
    _loadQualities();
    _arm();
  }

  @override
  void dispose() {
    _hide?.cancel();
    _c?.dispose();
    WakelockPlus.disable();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  bool get _live {
    final v = _c?.value;
    if (v == null || !v.isInitialized) return true;
    return v.duration.inSeconds <= 0 || v.duration.inHours > 24;
  }

  void _arm() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 4), () {
      if (mounted && (_c?.value.isPlaying ?? false)) {
        setState(() => _show = false);
      }
    });
  }

  void _poke() {
    setState(() => _show = true);
    _arm();
  }

  void _tap() {
    if (_show) {
      setState(() => _show = false);
    } else {
      _poke();
    }
  }

  void _onTick() {
    if (!mounted) return;
    final v = _c?.value;
    if (v != null && v.hasError && _err == null) {
      _err = 'انقطع البث أو حدث خطأ أثناء التشغيل.';
    }
    setState(() {});
  }

  Future<void> _open(String url, {Duration? at}) async {
    if (mounted) {
      setState(() {
        _busy = true;
        _err = null;
      });
    }
    final old = _c;
    VideoPlayerController? c;
    try {
      c = VideoPlayerController.networkUrl(Uri.parse(url));
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      if (at != null && at > Duration.zero) await c.seekTo(at);
      c.addListener(_onTick);
      await c.play();
      setState(() {
        _c = c;
        _busy = false;
      });
      if (old != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      }
    } catch (_) {
      await c?.dispose();
      if (mounted) {
        setState(() {
          _busy = false;
          _err = 'تعذّر تشغيل هذا البث. قد يكون الرابط متوقفاً أو غير مدعوم.';
        });
      }
    }
  }

  Future<void> _loadQualities() async {
    if (!widget.url.toLowerCase().contains('.m3u8')) return;
    try {
      final r = await http
          .get(Uri.parse(widget.url))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return;
      final lines = const LineSplitter().convert(r.body);
      final out = <_Q>[];
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].startsWith('#EXT-X-STREAM-INF')) continue;
        var j = i + 1;
        while (j < lines.length &&
            (lines[j].trim().isEmpty || lines[j].startsWith('#'))) {
          j++;
        }
        if (j >= lines.length) break;
        final res = RegExp(r'RESOLUTION=\d+x(\d+)').firstMatch(lines[i]);
        final bw = RegExp(r'BANDWIDTH=(\d+)').firstMatch(lines[i]);
        final label = res != null
            ? '${res.group(1)}p'
            : (bw != null
                ? '${(int.parse(bw.group(1)!) / 1000).round()} kbps'
                : 'جودة ${out.length + 1}');
        out.add(_Q(label,
            Uri.parse(widget.url).resolve(lines[j].trim()).toString()));
      }
      if (mounted && out.length > 1) setState(() => _qs = out);
    } catch (_) {}
  }

  Future<void> _pickQuality(String u) async {
    final at = _live ? null : _c?.value.position;
    setState(() => _curQ = u.isEmpty ? null : u);
    await _open(u.isEmpty ? widget.url : u, at: at);
  }

  void _seekBy(int s) {
    final c = _c;
    if (c == null || _live) return;
    final t = c.value.position + Duration(seconds: s);
    c.seekTo(t < Duration.zero ? Duration.zero : t);
  }

  void _toggle() {
    final c = _c;
    if (c == null || !c.value.isInitialized) return;
    c.value.isPlaying ? c.pause() : c.play();
    _poke();
  }

  void _rotate() {
    final land = MediaQuery.of(context).orientation == Orientation.landscape;
    if (land) {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      Future.delayed(const Duration(seconds: 1),
          () => SystemChrome.setPreferredOrientations(DeviceOrientation.values));
    } else {
      SystemChrome.setPreferredOrientations(
          [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    }
  }

  KeyEventResult _key(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.mediaPlayPause) {
      _toggle();
      return KeyEventResult.handled;
    }
    if (!_show) {
      if (k == LogicalKeyboardKey.select || k == LogicalKeyboardKey.enter) {
        _poke();
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.arrowLeft) {
        _seekBy(-10);
        return KeyEventResult.handled;
      }
      if (k == LogicalKeyboardKey.arrowRight) {
        _seekBy(10);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = d.inHours;
    return '${h > 0 ? '$h:' : ''}${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  Widget _controls(bool land) {
    final c = _c;
    final ready = c != null && c.value.isInitialized;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black87, Colors.transparent, Colors.black87],
        ),
      ),
      child: Column(children: [
        Row(children: [
          const BackButton(color: Colors.white),
          Expanded(
            child: Text(widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          if (_qs.isNotEmpty)
            PopupMenuButton<String>(
              icon: const Icon(Icons.high_quality, color: Colors.white),
              tooltip: 'الجودة',
              onSelected: _pickQuality,
              itemBuilder: (_) => [
                PopupMenuItem(
                    value: '',
                    child: Text(_curQ == null ? '✓ تلقائي' : 'تلقائي')),
                ..._qs.map((q) => PopupMenuItem(
                    value: q.url,
                    child: Text(_curQ == q.url ? '✓ ${q.label}' : q.label))),
              ],
            ),
          IconButton(
            icon: Icon(land ? Icons.fullscreen_exit : Icons.fullscreen,
                color: Colors.white),
            onPressed: _rotate,
          ),
        ]),
        const Spacer(),
        if (ready)
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (!_live)
                IconButton(
                    iconSize: 36,
                    color: Colors.white,
                    icon: const Icon(Icons.replay_10),
                    onPressed: () {
                      _seekBy(-10);
                      _poke();
                    }),
              IconButton(
                iconSize: 58,
                color: Colors.white,
                icon: Icon(c.value.isPlaying
                    ? Icons.pause_circle
                    : Icons.play_circle),
                onPressed: _toggle,
              ),
              if (!_live)
                IconButton(
                    iconSize: 36,
                    color: Colors.white,
                    icon: const Icon(Icons.forward_10),
                    onPressed: () {
                      _seekBy(10);
                      _poke();
                    }),
            ]),
          ),
        const Spacer(),
        if (ready)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: _live
                ? const Row(children: [
                    Icon(Icons.circle, color: Colors.red, size: 10),
                    SizedBox(width: 6),
                    Text('بث مباشر', style: TextStyle(color: Colors.white)),
                  ])
                : Directionality(
                    textDirection: TextDirection.ltr,
                    child: Column(children: [
                      VideoProgressIndicator(c, allowScrubbing: true),
                      const SizedBox(height: 4),
                      Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_fmt(c.value.position),
                                style: const TextStyle(color: Colors.white)),
                            Text(_fmt(c.value.duration),
                                style: const TextStyle(color: Colors.white)),
                          ]),
                    ]),
                  ),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final land = MediaQuery.of(context).orientation == Orientation.landscape;
    if (land != _lastLand) {
      _lastLand = land;
      WidgetsBinding.instance.addPostFrameCallback((_) =>
          SystemChrome.setEnabledSystemUIMode(
              land ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge));
    }
    final c = _c;
    final ready = c != null && c.value.isInitialized;
    final surface = Stack(children: [
      const Positioned.fill(child: ColoredBox(color: Colors.black)),
      if (ready)
        Center(
            child: AspectRatio(
                aspectRatio: c.value.aspectRatio, child: VideoPlayer(c))),
      if (_busy || (ready && c.value.isBuffering))
        const Center(child: CircularProgressIndicator()),
      if (_err != null)
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(_err!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white)),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _open(_curQ ?? widget.url),
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ]),
        ),
      if (_show) Positioned.fill(child: _controls(land)),
    ]);
    final video = GestureDetector(
        behavior: HitTestBehavior.opaque, onTap: _tap, child: surface);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        autofocus: true,
        onKeyEvent: _key,
        child: land
            ? SizedBox.expand(child: video)
            : SafeArea(
                child: Column(children: [
                  AspectRatio(aspectRatio: 16 / 9, child: video),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Text(widget.title,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ]),
              ),
      ),
    );
  }
}
