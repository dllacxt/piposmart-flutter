part of 'main.dart';

class AccountPage extends StatefulWidget {
  final Api api;
  final Json data;
  final VoidCallback exit;
  const AccountPage(this.api, this.data, this.exit, {super.key});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.data['name']);
  late final outlet = TextEditingController(text: widget.data['outlet']);
  bool saving = false;
  @override
  void dispose() {
    name.dispose();
    outlet.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await widget.api.call(
        '/profile',
        method: 'PUT',
        body: {'name': name.text.trim(), 'outlet': outlet.text.trim()},
      );
      if (mounted) {
        toast(context, 'Profil berhasil disimpan');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String? validate(String? value) {
    final n = value!.trim().length;
    return n < 2 || n > 100 ? 'Gunakan 2–100 karakter.' : null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profil Saya')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        box(
          Column(
            children: [
              const CircleAvatar(
                radius: 37,
                backgroundColor: Color(0xffffe4e5),
                child: Icon(Icons.person_outline, size: 42, color: red),
              ),
              gap(12),
              txt(widget.data['name'], 20, bold),
              gap(4),
              marker(widget.data['role'], red),
              gap(6),
              txt(widget.data['email'], 14, medium, grey),
            ],
          ),
        ),
        gap(16),
        box(
          Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                txt('Informasi akun', 18, bold),
                gap(6),
                txt('Perbarui nama pemilik dan nama outlet.', 13, medium, grey),
                gap(18),
                TextFormField(
                  controller: name,
                  validator: validate,
                  decoration: const InputDecoration(
                    labelText: 'Nama pemilik',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                gap(16),
                TextFormField(
                  controller: outlet,
                  validator: validate,
                  decoration: const InputDecoration(
                    labelText: 'Nama outlet',
                    prefixIcon: Icon(Icons.storefront_outlined),
                  ),
                ),
                gap(16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.email_outlined, color: grey),
                  title: const Text('Email'),
                  subtitle: Text(widget.data['email']),
                ),
                gap(12),
                FilledButton(
                  onPressed: saving ? null : save,
                  child: Text(saving ? 'Menyimpan…' : 'Simpan Perubahan'),
                ),
              ],
            ),
          ),
        ),
        gap(16),
        box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              txt('Keamanan akun', 18, bold),
              gap(8),
              txt(
                'Gunakan kata sandi yang kuat dan jaga akses ke akun Anda.',
                14,
                FontWeight.w400,
                grey,
              ),
              gap(8),
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PasswordPage(widget.api, widget.exit),
                  ),
                ),
                icon: const Icon(Icons.lock_outline),
                label: const Text('Ganti kata sandi'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class PasswordPage extends StatefulWidget {
  final Api api;
  final VoidCallback exit;
  const PasswordPage(this.api, this.exit, {super.key});
  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<PasswordPage> {
  final form = GlobalKey<FormState>();
  final current = TextEditingController(),
      next = TextEditingController(),
      repeat = TextEditingController();
  bool busy = false, hidden = true;
  @override
  void dispose() {
    current.dispose();
    next.dispose();
    repeat.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await widget.api.call(
        '/password',
        method: 'PUT',
        body: {'current': current.text, 'new': next.text},
      );
      widget.api.token = null;
      if (mounted) {
        widget.exit();
        toast(context, 'Kata sandi diperbarui. Silakan masuk kembali.');
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ganti Kata Sandi')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        box(
          Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                txt('Lindungi akun Anda', 20, bold),
                gap(8),
                txt(
                  'Gunakan minimal 12 karakter. Setelah disimpan, semua sesi akan berakhir.',
                  14,
                  medium,
                  grey,
                ),
                gap(20),
                field(
                  current,
                  'Kata sandi saat ini',
                  (v) => v!.isEmpty ? 'Masukkan kata sandi saat ini.' : null,
                ),
                gap(16),
                field(
                  next,
                  'Kata sandi baru',
                  (v) => v!.length < 12 || v.length > 72
                      ? 'Gunakan 12–72 karakter.'
                      : null,
                ),
                gap(16),
                field(
                  repeat,
                  'Ulangi kata sandi baru',
                  (v) => v != next.text ? 'Kata sandi belum sama.' : null,
                ),
                gap(20),
                FilledButton(
                  onPressed: busy ? null : save,
                  child: Text(busy ? 'Menyimpan…' : 'Perbarui Kata Sandi'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  Widget field(
    TextEditingController control,
    String label,
    String? Function(String?) validator,
  ) => TextFormField(
    controller: control,
    obscureText: hidden,
    validator: validator,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: const Icon(Icons.lock_outline),
      suffixIcon: IconButton(
        onPressed: () => setState(() => hidden = !hidden),
        icon: Icon(
          hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
      ),
    ),
  );
}
