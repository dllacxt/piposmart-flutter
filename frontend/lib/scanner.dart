part of 'main.dart';

int? parseOrder(String raw) {
  final match = RegExp(
    r'^(?:TR/)?([0-9]{1,10})$',
    caseSensitive: false,
  ).firstMatch(raw.trim());
  final id = int.tryParse(match?.group(1) ?? '') ?? 0;
  return id > 0 ? id : null;
}

class Scanner extends StatefulWidget {
  const Scanner({super.key});
  @override
  State<Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<Scanner> {
  final input = TextEditingController();
  bool camera = false, done = false;
  String? error;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void lookup(String raw) {
    if (done || !mounted) return;
    final id = parseOrder(raw);
    if (id == null) {
      setState(() => error = 'Masukkan nomor seperti TR/00001.');
      return;
    }
    done = true;
    Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan Nota')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (camera)
                SizedBox(
                  height: 260,
                  child: MobileScanner(
                    onDetect: (capture) {
                      for (final code in capture.barcodes) {
                        if (code.rawValue != null) lookup(code.rawValue!);
                      }
                    },
                    errorBuilder: (context, e) => const Center(
                      child: Text('Kamera tidak tersedia. Gunakan nomor nota.'),
                    ),
                  ),
                )
              else ...[
                gap(20),
                const Icon(Icons.qr_code_scanner_rounded, size: 96, color: red),
                gap(24),
              ],
              OutlinedButton.icon(
                onPressed: () => setState(() => camera = !camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(camera ? 'Tutup kamera' : 'Aktifkan kamera'),
              ),
              gap(20),
              txt('Atau ketik nomor transaksi', 16, bold),
              gap(12),
              TextField(
                controller: input,
                decoration: InputDecoration(
                  hintText: 'TR/00001',
                  errorText: error,
                ),
                onSubmitted: lookup,
              ),
              gap(16),
              FilledButton(
                onPressed: () => lookup(input.text),
                child: const Text('Cari Pesanan'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
