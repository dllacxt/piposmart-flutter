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
  bool busy = false, hidden = true;
  String? error;
  @override
  void dispose() {
    email.dispose();
    pass.dispose();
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
                      const Icon(
                        Icons.local_laundry_service_rounded,
                        color: white,
                        size: 32,
                      ),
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
                        txt('Selamat datang', 25, bold),
                        gap(5),
                        txt(
                          'Masuk untuk mengelola pesanan laundry.',
                          14,
                          medium,
                          grey,
                        ),
                        gap(25),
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
                          onFieldSubmitted: (_) => submit(),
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
                          validator: (v) => v!.length < 8
                              ? 'Gunakan minimal 8 karakter.'
                              : null,
                        ),
                        if (error != null) ...[
                          gap(14),
                          txt(error!, 14, medium, red),
                        ],
                        gap(22),
                        FilledButton(
                          onPressed: busy ? null : submit,
                          child: Text(busy ? 'Memeriksa…' : 'Masuk'),
                        ),
                        gap(8),
                        TextButton.icon(
                          onPressed: busy
                              ? null
                              : () {
                                  email.text = 'owner@example.com';
                                  pass.text = 'PipoDemo!26';
                                  submit();
                                },
                          icon: const Icon(Icons.play_circle_outline),
                          label: const Text('Coba akun demo'),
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
