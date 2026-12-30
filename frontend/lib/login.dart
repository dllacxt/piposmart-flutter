part of 'main.dart';

class Login extends StatefulWidget {
  final Api api;
  final VoidCallback done;
  const Login(this.api, this.done, {super.key});
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(), pass = TextEditingController();
  final name = TextEditingController(), outlet = TextEditingController();
  final confirmation = TextEditingController();
  bool busy = false, hidden = true, registering = false;
  String? error;
  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    name.dispose();
    outlet.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (registering) {
        await widget.api.register(
          name.text,
          outlet.text,
          email.text,
          pass.text,
        );
      }
      await widget.api.login(email.text, pass.text);
      if (mounted) widget.done();
    } catch (e) {
      if (mounted)
        setState(() {
          busy = false;
          error = '$e';
        });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SingleChildScrollView(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xffa90012), Color(0xffdc101b)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  gap(MediaQuery.sizeOf(context).height.clamp(550, 880) * .065),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const PipoMark(size: 26, color: white),
                      gap(7),
                      txt('Piposmart', 26, bold, white),
                    ],
                  ),
                  art('laundry', 184),
                  gap(20),
                ],
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -25),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: box(
                  Form(
                    key: form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        txt(
                          registering ? 'Buat akun' : 'Selamat datang',
                          25,
                          bold,
                        ),
                        gap(5),
                        txt(
                          registering
                              ? 'Daftar untuk mulai mengelola laundry.'
                              : 'Masuk untuk mengelola pesanan laundry.',
                          14,
                          medium,
                          grey,
                        ),
                        gap(25),
                        if (registering) ...[
                          TextFormField(
                            controller: name,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Nama',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            validator: (v) =>
                                v!.trim().runes.length < 2 ||
                                    v.trim().runes.length > 100
                                ? 'Nama harus 2–100 karakter.'
                                : null,
                          ),
                          gap(16),
                          TextFormField(
                            controller: outlet,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Nama outlet',
                              prefixIcon: Icon(Icons.store_outlined),
                            ),
                            validator: (v) =>
                                v!.trim().runes.length < 2 ||
                                    v.trim().runes.length > 100
                                ? 'Nama outlet harus 2–100 karakter.'
                                : null,
                          ),
                          gap(16),
                        ],
                        TextFormField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                          validator: (v) =>
                              RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                  .hasMatch(v!.trim())
                              ? null
                              : 'Masukkan alamat email yang valid.',
                        ),
                        gap(16),
                        TextFormField(
                          controller: pass,
                          obscureText: hidden,
                          onFieldSubmitted: (_) {
                            if (!registering) submit();
                          },
                          decoration: InputDecoration(
                            labelText: 'Kata sandi',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: hidden
                                  ? 'Tampilkan sandi'
                                  : 'Sembunyikan sandi',
                              onPressed: () => setState(() => hidden = !hidden),
                              icon: Icon(
                                hidden
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (v) {
                            if (!registering && v!.length < 8)
                              return 'Gunakan minimal 8 karakter.';
                            if (registering &&
                                (utf8.encode(v!).length < 12 ||
                                    utf8.encode(v).length > 72))
                              return 'Gunakan kata sandi 12–72 byte.';
                            return null;
                          },
                        ),
                        if (registering) ...[
                          gap(16),
                          TextFormField(
                            controller: confirmation,
                            obscureText: hidden,
                            onFieldSubmitted: (_) => submit(),
                            decoration: const InputDecoration(
                              labelText: 'Ulangi kata sandi',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            validator: (v) => v != pass.text
                                ? 'Kata sandi belum sama.'
                                : null,
                          ),
                        ],
                        if (error != null) ...[
                          gap(14),
                          txt(error!, 14, medium, red),
                        ],
                        gap(22),
                        FilledButton(
                          onPressed: busy ? null : submit,
                          child: Text(
                            busy
                                ? 'Memeriksa…'
                                : registering
                                ? 'Daftar'
                                : 'Masuk',
                          ),
                        ),
                        gap(8),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  registering = !registering;
                                  error = null;
                                  confirmation.clear();
                                  form.currentState?.reset();
                                }),
                          child: Text(
                            registering
                                ? 'Sudah punya akun? Masuk'
                                : 'Belum punya akun? Daftar',
                          ),
                        ),
                      ],
                    ),
                  ),
                  pad: 22,
                  radius: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
