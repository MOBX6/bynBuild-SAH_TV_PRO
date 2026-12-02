import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/repo.dart';

Widget netImage(String? url,
    {BoxFit fit = BoxFit.cover, IconData icon = Icons.tv}) {
  if (url == null) {
    return Center(child: Icon(icon, size: 34, color: Colors.white38));
  }
  return CachedNetworkImage(
    imageUrl: url,
    fit: fit,
    placeholder: (_, __) => const SizedBox.shrink(),
    errorWidget: (_, __, ___) =>
        const Center(child: Icon(Icons.broken_image, color: Colors.white38)),
  );
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 8),
        child: Text(text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      );
}

class ErrorBox extends StatelessWidget {
  final VoidCallback onRetry;
  const ErrorBox({super.key, required this.onRetry});
  @override
  Widget build(BuildContext context) => ListView(children: [
        SizedBox(
          height: 360,
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.wifi_off, size: 46, color: Colors.white54),
              const SizedBox(height: 12),
              const Text('تعذّر تحميل البيانات',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('تأكد من الاتصال بالإنترنت ومن إعدادات قاعدة البيانات',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white60)),
              ),
              FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('إعادة المحاولة')),
            ]),
          ),
        ),
      ]);
}

class EmptyBox extends StatelessWidget {
  final String msg;
  const EmptyBox(this.msg, {super.key});
  @override
  Widget build(BuildContext context) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
              height: 320,
              child: Center(
                  child: Text(msg,
                      style: const TextStyle(color: Colors.white60)))),
        ],
      );
}

class FutureView<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext, T) builder;
  const FutureView({super.key, required this.load, required this.builder});
  @override
  State<FutureView<T>> createState() => _FutureViewState<T>();
}

class _FutureViewState<T> extends State<FutureView<T>> {
  late Future<T> _f;
  @override
  void initState() {
    super.initState();
    _f = widget.load();
  }

  void _reload() => setState(() => _f = widget.load());

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: _f,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.hasError) return ErrorBox(onRetry: _reload);
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              try {
                await _f;
              } catch (_) {}
            },
            child: widget.builder(c, s.data as T),
          );
        },
      );
}

class MediaCard extends StatelessWidget {
  final Media m;
  final VoidCallback onTap;
  final bool logo;
  const MediaCard(
      {super.key, required this.m, required this.onTap, this.logo = false});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        onLongPress: () => Favs.i.toggle(m.id),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              Container(
                color: logo ? const Color(0xFF1B2338) : Colors.black12,
                padding: EdgeInsets.all(logo ? 12 : 0),
                child: netImage(m.image,
                    fit: logo ? BoxFit.contain : BoxFit.cover),
              ),
              Positioned(
                top: 0,
                left: 0,
                child: ListenableBuilder(
                  listenable: Favs.i,
                  builder: (_, __) => IconButton(
                    iconSize: 20,
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Favs.i.toggle(m.id),
                    icon: Icon(
                      Favs.i.has(m.id) ? Icons.favorite : Icons.favorite_border,
                      color: Favs.i.has(m.id)
                          ? Colors.redAccent
                          : Colors.white70,
                    ),
                  ),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(6),
            child: Text(m.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
        ]),
      ),
    );
  }
}
