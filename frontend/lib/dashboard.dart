part of 'main.dart';

class Shell extends StatefulWidget {
  final Api api;
  final VoidCallback exit;
  const Shell(this.api, this.exit, {super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0, summary = 0, revision = 0;
  Json data = {};
  Object? error;
  String status = '', filter = '', search = '';
  List<String> get states => List<String>.from(data['states']);
  Api get api => widget.api;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final value = await api.call('/dashboard');
      if (mounted)
        setState(() {
          data = value;
          error = null;
        });
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  void orders({String state = '', String group = '', String query = ''}) =>
      setState(() {
        tab = 1;
        status = state;
        filter = group;
        search = query;
        revision++;
      });
  Future<void> edit([Json? item]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => Editor(api, data, item)),
    );
    if (saved == true && mounted) {
      orders();
      await load();
      if (mounted)
        toast(
          context,
          item == null ? 'Pesanan ditambahkan' : 'Perubahan disimpan',
        );
    }
  }

  Future<void> detail(int id) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(builder: (_) => Detail(api, states, id)),
    );
    if (!mounted) return;
    if (result is Json) {
      await edit(result);
    } else if (result == true) {
      orders();
      await load();
      if (mounted) toast(context, 'Pesanan dihapus');
    }
  }

  Future<void> select(int index) async {
    if (index == 2) {
      final id = await Navigator.push<int>(
        context,
        MaterialPageRoute(builder: (_) => const Scanner()),
      );
      if (id != null && mounted) await detail(id);
      return;
    }
    if (index == 1) {
      orders();
    } else {
      setState(() => tab = index);
    }
    await load();
  }

  Future<void> findCustomer() async {
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) {
        String query = '';
        return AlertDialog(
          title: const Text('Cari pelanggan'),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Nama pelanggan'),
            onChanged: (value) => query = value,
            onSubmitted: (value) => Navigator.pop(ctx, value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, query),
              child: const Text('Cari transaksi'),
            ),
          ],
        );
      },
    );
    if (mounted && name != null) orders(query: name.trim());
  }

  void info(String title, Widget content) => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [txt(title, 21, bold), gap(16), content],
      ),
    ),
  );
  Widget nav() {
    const icons = [
      Icons.home_rounded,
      Icons.shopping_basket_rounded,
      Icons.qr_code_scanner_rounded,
      Icons.access_time_filled_rounded,
      Icons.person_rounded,
    ];
    const labels = ['Beranda', 'Transaksi', 'Scan', 'Status', 'Akun'];
    return Material(
      color: white,
      elevation: 12,
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(5, (i) {
            final color = tab == i ? red : grey;
            return Expanded(
              child: InkWell(
                onTap: () => select(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (i == 2)
                        const CircleAvatar(
                          radius: 20,
                          backgroundColor: red,
                          child: Icon(
                            Icons.qr_code_scanner,
                            color: white,
                            size: 25,
                          ),
                        )
                      else
                        SizedBox(
                          height: 40,
                          child: Icon(icons[i], size: 27, color: color),
                        ),
                      FittedBox(
                        child: txt(
                          labels[i],
                          12,
                          tab == i ? bold : medium,
                          color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (error != null)
      return Scaffold(
        body: retry(error!, () {
          setState(() => error = null);
          load();
        }),
      );
    if (data.isEmpty)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: tab == 1 || tab == 3
          ? AppBar(
              title: Text(tab == 1 ? 'Transaksi Outlet' : 'Status Orderan'),
              actions: [
                if (tab == 1)
                  IconButton(
                    tooltip: 'Tambah pesanan',
                    onPressed: () => edit(),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                gap(6),
              ],
            )
          : null,
      bottomNavigationBar: nav(),
      body: tab == 1
          ? _Orders(this, key: ValueKey(revision))
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: EdgeInsets.zero,
                physics: const AlwaysScrollableScrollPhysics(),
                children: tab == 0
                    ? home()
                    : tab == 3
                    ? progress()
                    : account(),
              ),
            ),
    );
  }

  Widget header({bool profile = false}) => Container(
    padding: const EdgeInsets.fromLTRB(20, 16, 16, 40),
    color: red,
    child: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 23,
                backgroundColor: white,
                child: Icon(
                  Icons.local_laundry_service_rounded,
                  color: red,
                  size: 31,
                ),
              ),
              gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    txt(data['name'], 18, bold, white),
                    txt(data['role'], 13, medium, white),
                  ],
                ),
              ),
              if (!profile)
                IconButton(
                  tooltip: 'Pesanan terlambat',
                  onPressed: () => orders(group: 'late'),
                  icon: Badge(
                    label: Text('${data['late']}'),
                    backgroundColor: const Color(0xffffcc4c),
                    textColor: ink,
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      size: 30,
                      color: white,
                    ),
                  ),
                ),
            ],
          ),
          gap(22),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    txt(
                      profile ? data['outlet'] : 'Hai, ${data['outlet']}',
                      17,
                      bold,
                      white,
                    ),
                    gap(3),
                    txt(
                      profile
                          ? data['email']
                          : '${data['total'] - data['counts'][3]} pesanan aktif',
                      13,
                      medium,
                      white,
                    ),
                  ],
                ),
              ),
              if (!profile)
                FilledButton.icon(
                  onPressed: () => edit(),
                  style: FilledButton.styleFrom(
                    backgroundColor: white,
                    foregroundColor: red,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Pesanan'),
                )
              else
                art('outlet', 54),
            ],
          ),
        ],
      ),
    ),
  );
  List<Widget> home() => [
    header(),
    Transform.translate(
      offset: const Offset(0, -22),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            box(
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: paper,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      children: List.generate(
                        3,
                        (i) => Expanded(
                          child: InkWell(
                            onTap: () => setState(() => summary = i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: i == summary
                                    ? const Color(0xffffdfe0)
                                    : paper,
                                borderRadius: BorderRadius.circular(28),
                              ),
                              child: FittedBox(
                                child: txt(
                                  ['Keuangan', 'Ringkasan', 'Outlet'][i],
                                  14,
                                  i == summary ? bold : medium,
                                  i == summary ? red : ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  gap(16),
                  if (summary == 2)
                    ListTile(
                      leading: art('outlet', 54),
                      title: txt(data['outlet'], 17, bold),
                      subtitle: Text(
                        '${data['customers']} pelanggan • ${data['total']} transaksi',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => select(4),
                    )
                  else
                    metrics(),
                ],
              ),
              pad: 14,
            ),
            gap(16),
            box(
              Column(
                children: [
                  Row(
                    children: [
                      shortcut('basket', 'Pesanan', () => orders()),
                      shortcut(
                        'service',
                        'Layanan',
                        () => info(
                          'Layanan',
                          Column(
                            children: [
                              for (String name in data['services'])
                                ListTile(
                                  title: Text(name),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () {
                                    Navigator.pop(context);
                                    orders(query: name);
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                      shortcut('customer', 'Pelanggan', findCustomer),
                      shortcut('orders', 'Status', () => select(3)),
                    ],
                  ),
                  gap(18),
                  Row(
                    children: [
                      shortcut(
                        'outlet',
                        'Outlet',
                        () => setState(() => summary = 2),
                      ),
                      shortcut('income', 'Lunas', () => orders(group: 'paid')),
                      shortcut(
                        'debt',
                        'Piutang',
                        () => orders(group: 'unpaid'),
                      ),
                      shortcut(
                        'report',
                        'Laporan',
                        () => info('Laporan usaha', metrics(finance: true)),
                      ),
                    ],
                  ),
                ],
              ),
              pad: 12,
            ),
            gap(20),
            txt('Pantau pesanan', 17, bold),
            gap(10),
            box(
              Column(
                children: [
                  for (int i = 0; i < 4; i++)
                    InkWell(
                      onTap: () => orders(state: states[i]),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 98,
                              child: txt(states[i], 13, medium),
                            ),
                            Expanded(
                              child: LinearProgressIndicator(
                                value: data['total'] == 0
                                    ? 0
                                    : data['counts'][i] / data['total'],
                                color: colors[i],
                                backgroundColor: paper,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            gap(14),
                            txt('${data['counts'][i]}', 14, bold),
                            const Icon(
                              Icons.chevron_right,
                              size: 18,
                              color: grey,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              pad: 14,
            ),
          ],
        ),
      ),
    ),
  ];
  Widget shortcut(String icon, String name, VoidCallback action) => Expanded(
    child: InkWell(
      onTap: action,
      child: Column(
        children: [
          art(icon, 47),
          gap(7),
          FittedBox(child: txt(name, 13, medium)),
        ],
      ),
    ),
  );
  Widget metrics({bool finance = false}) {
    final cash = finance || summary == 0;
    final values = cash
        ? [
            money(data['paid']),
            money(data['revenue']),
            money(data['revenue'] - data['paid']),
            '${data['total']}',
          ]
        : List<String>.generate(4, (i) => '${data['counts'][i]}');
    final labels = cash
        ? ['Sudah dibayar', 'Penjualan', 'Piutang', 'Transaksi']
        : states;
    Widget tile(int i) => Expanded(
      child: InkWell(
        onTap: () {
          if (finance) Navigator.pop(context);
          if (cash) {
            orders(group: ['paid', '', 'unpaid', ''][i]);
          } else {
            orders(state: states[i]);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          decoration: BoxDecoration(
            color: const [
              Color(0xffe6f5e9),
              Color(0xfffff3d7),
              Color(0xffe1f2ff),
              Color(0xffffe4eb),
            ][i],
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            children: [
              art(['income', 'sales', 'debt', 'orders'][i], 32),
              gap(7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      child: txt(
                        labels[i],
                        12,
                        medium,
                        const Color(0xff615964),
                      ),
                    ),
                    gap(4),
                    FittedBox(child: txt(values[i], 17, bold)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      children: [
        Row(children: [tile(0), gap(10), tile(1)]),
        gap(10),
        Row(children: [tile(2), gap(10), tile(3)]),
      ],
    );
  }

  List<Widget> progress() => [
    Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          txt('Hai, ${data['outlet']}', 18, bold),
          gap(3),
          txt('Berikut perkembangan pesananmu.', 14, medium, grey),
          gap(20),
          for (int i = 0; i < 3; i++) ...[
            Container(
              decoration: BoxDecoration(
                color: const [Color(0xff6e2bb1), red, Color(0xfff3c551)][i],
                borderRadius: BorderRadius.circular(19),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned(
                    right: -50,
                    top: -30,
                    child: CircleAvatar(
                      radius: 123,
                      backgroundColor: white.withValues(alpha: .16),
                    ),
                  ),
                  Positioned(
                    right: 28,
                    top: 2,
                    child: art(['laundry', 'shop', 'machine'][i], 120),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(21, 20, 18, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        txt(
                          ['Selesai', 'Terlambat', 'Harus Selesai'][i],
                          18,
                          bold,
                          i == 2 ? ink : white,
                        ),
                        gap(10),
                        Container(
                          width: 59,
                          height: 59,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              width: 2.5,
                              color: i == 2 ? ink : white,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: txt(
                            '${[data['counts'][3], data['late'], data['open']][i]}',
                            26,
                            bold,
                            i == 2 ? ink : white,
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: white,
                              foregroundColor: ink,
                              minimumSize: const Size(112, 36),
                            ),
                            onPressed: () => i == 0
                                ? orders(state: 'Selesai')
                                : orders(group: i == 1 ? 'late' : 'open'),
                            label: const Text('Lihat Detail'),
                            icon: const Icon(Icons.chevron_right, size: 18),
                            iconAlignment: IconAlignment.end,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            gap(15),
          ],
        ],
      ),
    ),
  ];
  List<Widget> account() => [
    header(profile: true),
    Transform.translate(
      offset: const Offset(0, -20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            box(
              Column(
                children: [
                  option(
                    Icons.person_outline,
                    'Profil Saya',
                    Colors.blue,
                    () => info(
                      'Profil Saya',
                      Text(
                        '${data['name']} • ${data['role']}\n${data['email']}\n${data['outlet']}',
                      ),
                    ),
                  ),
                  option(
                    Icons.receipt_long_outlined,
                    'Nota Transaksi',
                    Colors.teal,
                    () => orders(),
                  ),
                  option(
                    Icons.storefront_outlined,
                    'Outlet Saya',
                    Colors.orange,
                    () {
                      setState(() {
                        tab = 0;
                        summary = 2;
                      });
                    },
                  ),
                  option(
                    Icons.qr_code_rounded,
                    'Cara Scan',
                    Colors.purple,
                    () => info(
                      'Cara Scan',
                      const Text(
                        'Buka detail transaksi untuk melihat QR nota. Gunakan kamera perangkat lain di menu Scan atau ketik nomor transaksi, misalnya TR/00001.',
                      ),
                    ),
                  ),
                  option(
                    Icons.privacy_tip_outlined,
                    'Kebijakan Privasi',
                    Colors.pink,
                    () => info(
                      'Privasi demo',
                      const Text(
                        'Sesi disimpan di memori sampai keluar atau aplikasi ditutup. Pesanan tersimpan di database demo. Gunakan nama fiktif saat mencoba aplikasi.',
                      ),
                    ),
                  ),
                  option(
                    Icons.info_outline,
                    'Tentang Piposmart',
                    Colors.deepOrange,
                    () => info(
                      'Piposmart 1.0.0',
                      const Text(
                        'Aplikasi demo untuk mengelola transaksi, pembayaran, dan tenggat pesanan laundry.',
                      ),
                    ),
                  ),
                ],
              ),
              pad: 5,
            ),
            gap(24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                txt('Piposmart 1.0.0', 13, medium, grey),
                txt('#pakePIPOSMARTaja', 13, bold),
              ],
            ),
            gap(12),
            FilledButton.icon(
              onPressed: () async {
                if (await confirm(
                  context,
                  'Keluar dari akun?',
                  'Sesi di semua perangkat akan diakhiri.',
                  'Keluar',
                )) {
                  try {
                    await api.logout();
                  } catch (_) {
                    if (mounted)
                      toast(
                        context,
                        'Sesi lokal dihapus. Server tidak terhubung.',
                      );
                  }
                  if (mounted) widget.exit();
                }
              },
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
            ),
          ],
        ),
      ),
    ),
  ];
  Widget option(IconData icon, String title, Color color, VoidCallback onTap) =>
      ListTile(
        minTileHeight: 68,
        shape: const Border(bottom: BorderSide(color: paper)),
        leading: Icon(icon, color: color, size: 26),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right, color: grey),
        onTap: onTap,
      );
}
