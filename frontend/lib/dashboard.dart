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

  Future<void> openOperations(String kind) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            OperationsPage(api, kind, (term) => orders(query: term)),
      ),
    );
    if (mounted) load();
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
                            shadows: [
                              Shadow(
                                color: Color(0x99000000),
                                blurRadius: 3,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        )
                      else if (i == 0)
                        SizedBox(
                          height: 40,
                          child: Center(
                            child: PipoMark(size: 23, color: color),
                          ),
                        )
                      else
                        SizedBox(
                          height: 40,
                          child: Center(
                            child: RaisedImage(
                              path:
                                  'assets/${i == 1
                                      ? 'basket'
                                      : i == 3
                                      ? 'nav_status'
                                      : 'nav_profile'}.webp',
                              size: 29,
                              color: color,
                            ),
                          ),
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
                child: PipoMark(size: 24),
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
                  tooltip: 'Notifikasi',
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            NotificationsPage(api, (id) => detail(id)),
                      ),
                    );
                    if (mounted) load();
                  },
                  icon: Badge(
                    isLabelVisible: data['late'] > 0,
                    label: Text(data['late'] > 99 ? '99+' : '${data['late']}'),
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
                      profile ? data['email'] : 'Semangat tingkatkan omzet',
                      13,
                      medium,
                      white,
                    ),
                  ],
                ),
              ),
              if (!profile)
                Row(
                  children: [
                    headerAction(
                      Icons.history_rounded,
                      'History',
                      () => orders(),
                    ),
                    gap(8),
                    headerAction(
                      Icons.account_balance_wallet_outlined,
                      'Top Up',
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const TopUpPage()),
                      ),
                    ),
                  ],
                )
              else
                art('outlet', 54),
            ],
          ),
        ],
      ),
    ),
  );
  Widget headerAction(IconData icon, String label, VoidCallback action) =>
      InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          child: Column(
            children: [
              Icon(icon, color: white, size: 27),
              gap(4),
              txt(label, 12, medium, white),
            ],
          ),
        ),
      );

  Widget profileHeader() => Container(
    color: red,
    padding: const EdgeInsets.fromLTRB(24, 18, 24, 46),
    child: SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      data['name'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: bold,
                        color: white,
                        height: 1.2,
                      ),
                    ),
                  ),
                  gap(8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xffffb934),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: txt(data['role'], 12, bold, white),
                  ),
                ],
              ),
              gap(10),
              Row(
                children: [
                  RaisedImage(path: 'assets/outlet_profile.webp', size: 42),
                  gap(10),
                  Expanded(
                    child: Text(
                      data['outlet'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: bold,
                        color: white,
                      ),
                    ),
                  ),
                ],
              ),
              gap(13),
              Row(
                children: [
                  Expanded(
                    child: Material(
                      color: white,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => info(
                          'Membership',
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              txt('0 Hari', 22, bold),
                              gap(8),
                              const Text(
                                'Ini adalah data contoh pada aplikasi demo. Status membership belum terhubung ke layanan Piposmart.',
                              ),
                            ],
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.history_rounded,
                                color: grey,
                                size: 27,
                              ),
                              gap(7),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Membership',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: ink,
                                        ),
                                      ),
                                    ),
                                    txt('0 Hari', 13, bold),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  gap(9),
                  Expanded(
                    child: Material(
                      color: const Color(0xffa4a4a4),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => info(
                          'Paket',
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              txt('Belum ada paket', 18, bold),
                              gap(8),
                              const Text(
                                'Informasi ini merupakan contoh. Pilihan paket dan pembelian tidak terhubung di aplikasi demo.',
                              ),
                            ],
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 17,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.point_of_sale_rounded,
                                color: white,
                                size: 24,
                              ),
                              gap(5),
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: txt('NO PACKAGE YET', 12, bold, white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );

  void showLink(String title, String explanation, String link) => info(
    title,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        txt(explanation, 15),
        gap(14),
        SelectableText(link),
        gap(16),
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: link));
            if (mounted) {
              Navigator.pop(context);
              toast(context, 'Tautan disalin');
            }
          },
          icon: const Icon(Icons.copy_outlined),
          label: const Text('Salin Tautan'),
        ),
      ],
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
                        () => openOperations('services'),
                      ),
                      shortcut(
                        'customer',
                        'Pelanggan',
                        () => openOperations('customers'),
                      ),
                      shortcut(
                        'team',
                        'Karyawan',
                        () => openOperations('employees'),
                      ),
                    ],
                  ),
                  gap(18),
                  Row(
                    children: [
                      shortcut('outlet', 'Tambah Outlet', () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AccountPage(api, data, widget.exit),
                          ),
                        );
                        if (mounted) load();
                      }),
                      shortcut(
                        'expense',
                        'Pengeluaran',
                        () => openOperations('expenses'),
                      ),
                      shortcut(
                        'report',
                        'Laporan Usaha',
                        () => info('Laporan usaha', metrics(finance: true)),
                      ),
                      shortcut('all', 'Lihat Semua', allMenus),
                    ],
                  ),
                ],
              ),
              pad: 12,
            ),
            gap(16),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PromoPage(() => openOperations('services')),
                  ),
                ),
                icon: art('promo', 24),
                label: const Text('Lihat Promo'),
              ),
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
  void allMenus() => info(
    'Semua Menu',
    Column(
      children: [
        ListTile(
          leading: art('basket', 36),
          title: const Text('Pesanan'),
          subtitle: const Text('Lihat dan kelola transaksi'),
          onTap: () {
            Navigator.pop(context);
            orders();
          },
        ),
        ListTile(
          leading: art('customer', 36),
          title: const Text('Pelanggan'),
          subtitle: const Text('Cari transaksi berdasarkan nama'),
          onTap: () {
            Navigator.pop(context);
            openOperations('customers');
          },
        ),
        ListTile(
          leading: art('service', 36),
          title: const Text('Layanan'),
          subtitle: const Text('Daftar layanan dan transaksi'),
          onTap: () {
            Navigator.pop(context);
            openOperations('services');
          },
        ),
        ListTile(
          leading: art('team', 36),
          title: const Text('Karyawan'),
          subtitle: const Text('Kelola anggota outlet'),
          onTap: () {
            Navigator.pop(context);
            openOperations('employees');
          },
        ),
        ListTile(
          leading: art('expense', 36),
          title: const Text('Pengeluaran'),
          subtitle: const Text('Catat biaya operasional'),
          onTap: () {
            Navigator.pop(context);
            openOperations('expenses');
          },
        ),
        ListTile(
          leading: art('report', 36),
          title: const Text('Laporan Usaha'),
          subtitle: const Text('Lihat ringkasan pembayaran'),
          onTap: () {
            Navigator.pop(context);
            info('Laporan usaha', metrics(finance: true));
          },
        ),
        ListTile(
          leading: art('debt', 36),
          title: const Text('Piutang'),
          subtitle: const Text('Transaksi yang belum lunas'),
          onTap: () {
            Navigator.pop(context);
            orders(group: 'unpaid');
          },
        ),
        ListTile(
          leading: art('orders', 36),
          title: const Text('Status Pesanan'),
          subtitle: const Text('Pantau pekerjaan outlet'),
          onTap: () {
            Navigator.pop(context);
            select(3);
          },
        ),
      ],
    ),
  );
  Widget shortcut(String icon, String name, VoidCallback action) => Expanded(
    child: InkWell(
      onTap: action,
      child: Column(
        children: [
          SizedBox(
            width: 58,
            height: 58,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                const SizedBox(
                  width: 56,
                  height: 56,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xfffce8e4),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                if (icon == 'all')
                  SizedBox(
                    width: 31,
                    height: 31,
                    child: GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 5,
                      mainAxisSpacing: 5,
                      physics: const NeverScrollableScrollPhysics(),
                      children: List.generate(
                        4,
                        (_) => const DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0xff55535a),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x77000000),
                                blurRadius: 3,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Positioned(
                    top: -3,
                    child: RaisedImage(path: 'assets/$icon.webp', size: 54),
                  ),
              ],
            ),
          ),
          gap(7),
          SizedBox(
            height: 34,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: medium,
                  height: 1.25,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  Widget metrics({bool finance = false}) {
    final cash = finance || summary == 0;
    final values = cash
        ? [
            money(data['paid'] - data['expenses']),
            money(data['revenue']),
            money(data['expenses']),
            money(data['paid']),
          ]
        : List<String>.generate(4, (i) => '${data['counts'][i]}');
    final labels = cash
        ? ['Penerimaan Bersih', 'Penjualan', 'Pengeluaran', 'Sudah Dibayar']
        : states;
    Widget tile(int i) => Expanded(
      child: InkWell(
        onTap: () {
          if (finance) Navigator.pop(context);
          if (cash) {
            if (i == 2) {
              openOperations('expenses');
            } else {
              orders(group: ['paid', '', '', 'paid'][i]);
            }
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
              art(['income', 'sales', 'expense', 'orders'][i], 32),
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
    profileHeader(),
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
                    () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AccountPage(api, data, widget.exit),
                        ),
                      );
                      if (mounted) load();
                    },
                  ),
                  option(
                    Icons.lock_outline,
                    'Ganti Kata Sandi',
                    Colors.deepOrange,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PasswordPage(api, widget.exit),
                      ),
                    ),
                  ),
                  option(
                    Icons.print_outlined,
                    'Printer & Nota',
                    Colors.teal,
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReceiptSettingsPage(() => orders()),
                      ),
                    ),
                  ),
                  option(
                    Icons.star_border_rounded,
                    'Berikan Ulasan PlayStore',
                    Colors.pink,
                    () => showLink(
                      'Ulasan PlayStore',
                      'Tautan berikut menuju halaman aplikasi Piposmart resmi di Play Store. Demo penilaian ini bukan aplikasi yang diterbitkan tersebut.',
                      'https://play.google.com/store/apps/details?id=com.piposmart.app',
                    ),
                  ),
                  option(
                    Icons.description_outlined,
                    'Syarat dan Ketentuan',
                    Colors.teal,
                    () => info(
                      'Syarat dan Ketentuan',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          txt('Penggunaan demo', 17, bold),
                          gap(8),
                          const Text(
                            'Aplikasi ini disiapkan untuk penilaian teknis. Gunakan data fiktif dan jangan memasukkan data pelanggan yang sebenarnya.',
                          ),
                          gap(14),
                          txt('Transaksi', 17, bold),
                          gap(8),
                          const Text(
                            'Status pembayaran dicatat secara manual. Demo ini tidak memproses pembayaran atau mengirimkan nota kepada pelanggan.',
                          ),
                        ],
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
                    () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AccountPage(api, data, widget.exit),
                        ),
                      );
                      if (mounted) load();
                    },
                  ),
                  option(
                    Icons.qr_code_rounded,
                    'Cara Scan',
                    Colors.purple,
                    () => info(
                      'Cara Scan',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 60,
                            color: red,
                          ),
                          gap(16),
                          txt('Temukan transaksi dengan mudah', 18, bold),
                          gap(10),
                          const Text(
                            '1. Buka detail transaksi untuk menampilkan QR nota.\n\n2. Pilih Scan dan aktifkan kamera, lalu arahkan kamera ke QR.\n\n3. Jika kamera tidak tersedia, masukkan nomor nota seperti TR/00001.',
                          ),
                          gap(18),
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              select(2);
                            },
                            icon: const Icon(Icons.qr_code_scanner),
                            label: const Text('Buka Scan'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  option(
                    Icons.privacy_tip_outlined,
                    'Kebijakan Privasi',
                    Colors.pink,
                    () => info(
                      'Privasi demo',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          txt('Data yang digunakan', 17, bold),
                          gap(8),
                          const Text(
                            'Aplikasi menyimpan nama pelanggan, layanan, pembayaran dan tanggal pesanan di database outlet.',
                          ),
                          gap(16),
                          txt('Sesi dan keamanan', 17, bold),
                          gap(8),
                          const Text(
                            'Token sesi disimpan di memori. Keluar atau mengganti kata sandi akan mengakhiri sesi akun.',
                          ),
                          gap(16),
                          txt('Lingkungan demo', 17, bold),
                          gap(8),
                          const Text(
                            'Gunakan data fiktif saat mencoba aplikasi. Kebijakan ini menjelaskan demo lokal dan belum menjadi kebijakan layanan produksi.',
                          ),
                        ],
                      ),
                    ),
                  ),
                  option(
                    Icons.info_outline,
                    'Tentang Piposmart',
                    Colors.deepOrange,
                    () => info(
                      'Piposmart 1.0.0',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          txt('Kelola laundry dalam satu tempat', 18, bold),
                          gap(10),
                          const Text(
                            'Piposmart membantu pemilik outlet mencatat pesanan, memantau pembayaran, dan melihat perkembangan pekerjaan.',
                          ),
                          gap(16),
                          const ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.receipt_long_outlined,
                              color: red,
                            ),
                            title: Text('Transaksi dan nota'),
                            subtitle: Text(
                              'Cari, perbarui status, dan tampilkan QR nota.',
                            ),
                          ),
                          const ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.insights_outlined, color: red),
                            title: Text('Ringkasan usaha'),
                            subtitle: Text(
                              'Pantau pembayaran dan pesanan yang terlambat.',
                            ),
                          ),
                          const ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.info_outline, color: red),
                            title: Text('Versi 1.0.0'),
                            subtitle: Text('Prototipe untuk penilaian teknis.'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  option(
                    Icons.share_outlined,
                    'Bagikan Aplikasi',
                    Colors.blue,
                    () => showLink(
                      'Bagikan Aplikasi',
                      'Salin tautan situs resmi Piposmart. Repository proyek penilaian tetap bersifat privat.',
                      'https://www.piposmart.com/',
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
        leading: switch (title) {
          'Printer & Nota' => art('printer', 32),
          'Syarat dan Ketentuan' => art('terms', 32),
          'Kebijakan Privasi' => art('privacy', 32),
          'Tentang Piposmart' => art('about', 32),
          _ => Icon(icon, color: color, size: 26),
        },
        title: Text(title),
        trailing: const Icon(Icons.chevron_right, color: grey),
        onTap: onTap,
      );
}
