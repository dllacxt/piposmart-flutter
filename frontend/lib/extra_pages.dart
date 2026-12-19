part of 'main.dart';

class TopUpPage extends StatefulWidget {
  const TopUpPage({super.key});
  @override
  State<TopUpPage> createState() => _TopUpPageState();
}

class _TopUpPageState extends State<TopUpPage> {
  int amount = 50000;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Top Up')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xffffe9e9),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: red,
                    ),
                  ),
                  gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        txt('Top Up Piposmart', 19, bold),
                        txt('Pratinjau pengisian saldo', 13, medium, grey),
                      ],
                    ),
                  ),
                ],
              ),
              gap(18),
              const Text(
                'Pilih nominal untuk melihat rincian. Ini adalah simulasi dan tidak melakukan pembayaran.',
              ),
              gap(16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in [25000, 50000, 100000, 200000])
                    ChoiceChip(
                      label: Text(money(value)),
                      selected: value == amount,
                      onSelected: (_) => setState(() => amount = value),
                    ),
                ],
              ),
              gap(16),
              FilledButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Rincian simulasi'),
                    content: Text(
                      'Nominal ${money(amount)}\n\nTidak ada pembayaran atau perubahan saldo yang dilakukan.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Tutup'),
                      ),
                    ],
                  ),
                ),
                child: const Text('Lihat Rincian'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class PromoPage extends StatelessWidget {
  final VoidCallback services;
  const PromoPage(this.services, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Promo')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: art('promo', 70)),
              gap(12),
              Center(child: txt('Ide untuk outlet Anda', 20, bold)),
              gap(8),
              const Text(
                'Susun penawaran dari layanan laundry Anda. Halaman ini adalah contoh dan tidak membuat promo aktif otomatis.',
                textAlign: TextAlign.center,
              ),
              gap(18),
              const ListTile(
                leading: Icon(Icons.local_offer_outlined, color: red),
                title: Text('Paket layanan'),
                subtitle: Text(
                  'Gabungkan layanan yang sering dipilih pelanggan.',
                ),
              ),
              const ListTile(
                leading: Icon(Icons.schedule_outlined, color: red),
                title: Text('Penawaran waktu tertentu'),
                subtitle: Text('Rencanakan promo saat outlet lebih sepi.'),
              ),
              gap(12),
              FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  services();
                },
                child: const Text('Lihat Layanan'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class ReceiptSettingsPage extends StatelessWidget {
  final VoidCallback openOrders;
  const ReceiptSettingsPage(this.openOrders, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Printer & Nota')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        box(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: art('printer', 70)),
              gap(16),
              Center(child: txt('Nota transaksi', 20, bold)),
              gap(10),
              const Text(
                'Setiap transaksi memiliki halaman detail berisi layanan, total, dan QR nota. Buka transaksi untuk melihat contoh nota.',
                textAlign: TextAlign.center,
              ),
              gap(16),
              const ListTile(
                leading: Icon(Icons.receipt_long_outlined, color: red),
                title: Text('Detail dan QR nota'),
                subtitle: Text('Tersedia di setiap transaksi.'),
              ),
              const ListTile(
                leading: Icon(Icons.print_outlined, color: grey),
                title: Text('Printer fisik'),
                subtitle: Text('Koneksi printer belum dihubungkan pada demo.'),
              ),
              gap(12),
              FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  openOrders();
                },
                child: const Text('Lihat Transaksi'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
