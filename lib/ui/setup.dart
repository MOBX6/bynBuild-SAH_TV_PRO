import 'package:flutter/material.dart';
import '../core/config.dart';
import '../core/repo.dart';

class SetupPage extends StatefulWidget {
  final VoidCallback onDone;
  const SetupPage({super.key, required this.onDone});
  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  final _url = TextEditingController();
  final _key = TextEditingController();
  bool _busy = false;
  String? _err;

  Future<void> _go() async {
    final u = _url.text.trim();
    final k = _key.text.trim();
    if (!u.startsWith('https://') || k.isEmpty) {
      setState(() => _err = 'أدخل رابط المشروع (https://...) والمفتاح العام anon');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    await Cfg.save(u, k);
    final ok = await Cfg.connect();
    if (!ok) {
      setState(() {
        _busy = false;
        _err = 'تعذّر الاتصال، تحقق من البيانات';
      });
      return;
    }
    try {
      await db.from('media').select('id').limit(1);
      widget.onDone();
    } catch (_) {
      setState(() {
        _busy = false;
        _err =
            'تعذّر قراءة قاعدة البيانات. تأكد من الرابط والمفتاح ومن تنفيذ schema.sql';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.live_tv,
                      size: 64, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 8),
                  const Text('SAH TV PRO',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  const Text('اربط التطبيق بقاعدة بياناتك السحابية (Supabase)',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _url,
                    textDirection: TextDirection.ltr,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                        labelText: 'Project URL', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _key,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                        labelText: 'anon public key',
                        border: OutlineInputBorder()),
                  ),
                  if (_err != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_err!,
                          style: const TextStyle(color: Colors.redAccent)),
                    ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _go,
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('اتصال'),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}
