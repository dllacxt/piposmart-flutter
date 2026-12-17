part of 'main.dart';

const filters = {
  '': 'Semua',
  'paid': 'Lunas',
  'unpaid': 'Belum lunas',
  'late': 'Terlambat',
  'open': 'Harus selesai',
};

class _Orders extends StatefulWidget {
  final _ShellState shell;
  const _Orders(this.shell, {super.key});
  @override
  State<_Orders> createState() => _OrdersState();
}

class _OrdersState extends State<_Orders> {
  _ShellState get shell => widget.shell;
  late final TextEditingController search = TextEditingController(
    text: shell.search,
  );
  late String state = shell.status, filter = shell.filter;
  String sort = 'created';
  Timer? delay;
  int page = 1;
  final scroll = ScrollController();
  late Future<Json> future = fetch();
  Future<Json> fetch() => shell.api.call(
    '/items',
    query: {
      'page': '$page',
      'status': state,
      'filter': filter,
      'sort': sort,
      'q': search.text,
    },
  );
  void refresh([int target = 1]) {
    delay?.cancel();
    setState(() {
      page = target;
      future = fetch();
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  void dispose() {
    delay?.cancel();
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
        child: TextField(
          controller: search,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Cari nama, layanan, atau nomor',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              tooltip: 'Hapus pencarian',
              onPressed: () {
                search.clear();
                refresh();
              },
              icon: const Icon(Icons.close, size: 19),
            ),
            isDense: true,
          ),
          onChanged: (_) {
            delay?.cancel();
            delay = Timer(const Duration(milliseconds: 350), refresh);
          },
          onSubmitted: (_) => refresh(),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  sort = sort == 'created' ? 'due' : 'created';
                  refresh();
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: white,
                  foregroundColor: ink,
                ),
                icon: const Icon(Icons.date_range_outlined, size: 18),
                label: FittedBox(
                  child: Text(sort == 'created' ? 'Tgl Buat' : 'Estimasi'),
                ),
              ),
            ),
            gap(10),
            Expanded(
              child: PopupMenuButton<String>(
                onSelected: (v) {
                  filter = v;
                  refresh();
                },
                itemBuilder: (_) => filters.entries
                    .map(
                      (e) => PopupMenuItem(value: e.key, child: Text(e.value)),
                    )
                    .toList(),
                child: box(
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.filter_alt_outlined, size: 19),
                      gap(6),
                      Flexible(
                        child: Text(
                          filters[filter]!,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down),
                    ],
                  ),
                  pad: 10,
                ),
              ),
            ),
          ],
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(14, 5, 10, 8),
        child: Row(
          children: [
            for (final s in ['', ...shell.states])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  showCheckmark: false,
                  selected: state == s,
                  selectedColor: s == ''
                      ? red
                      : colors[shell.states.indexOf(s)],
                  backgroundColor: white,
                  label: txt(
                    s.isEmpty
                        ? 'Semua  ${shell.data['total']}'
                        : '$s  ${shell.data['counts'][shell.states.indexOf(s)]}',
                    13,
                    medium,
                    state == s ? white : ink,
                  ),
                  onSelected: (_) {
                    state = s;
                    refresh();
                  },
                ),
              ),
          ],
        ),
      ),
      Expanded(
        child: FutureBuilder<Json>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (snapshot.hasError) return retry(snapshot.error!, refresh);
            final data = snapshot.requireData;
            final items = List<Json>.from(data['items']);
            if (items.isEmpty)
              return SingleChildScrollView(
                child: Column(
                  children: [
                    gap(30),
                    art('empty', 140),
                    txt('Tidak ada pesanan', 18, bold),
                    gap(10),
                    TextButton(
                      onPressed: () => shell.orders(),
                      child: const Text('Atur ulang filter'),
                    ),
                  ],
                ),
              );
            return RefreshIndicator(
              onRefresh: () async {
                await shell.load();
                if (mounted) refresh();
              },
              child: ListView.builder(
                controller: scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(15, 0, 15, 20),
                itemCount: items.length + 1,
                itemBuilder: (context, i) {
                  if (i == items.length)
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: 'Sebelumnya',
                          onPressed: page > 1 ? () => refresh(page - 1) : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Text(
                          '$page / ${data['pages']}   •   ${data['total']} transaksi',
                        ),
                        IconButton(
                          tooltip: 'Selanjutnya',
                          onPressed: page < data['pages']
                              ? () => refresh(page + 1)
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    );
                  final item = items[i];
                  final color = colors[shell.states.indexOf(item['status'])];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: box(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              txt(code(item['id']), 14, bold, red),
                              payment(item),
                            ],
                          ),
                          gap(8),
                          txt(item['customer'], 19, bold),
                          gap(3),
                          txt(
                            "${item['service']}  •  ${stamp(item['created'])}",
                            13,
                            medium,
                            grey,
                          ),
                          gap(13),
                          Row(
                            children: [
                              Icon(
                                Icons.local_laundry_service_outlined,
                                size: 20,
                                color: color,
                              ),
                              gap(5),
                              Expanded(
                                child: txt(item['status'], 14, bold, color),
                              ),
                              Expanded(
                                child: FittedBox(
                                  alignment: Alignment.centerRight,
                                  fit: BoxFit.scaleDown,
                                  child: txt(
                                    money(item['price'] * item['quantity']),
                                    17,
                                    bold,
                                    red,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    txt('Estimasi diambil', 12, medium, grey),
                                    gap(3),
                                    txt(stamp(item['due']), 13, bold),
                                  ],
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () => shell.detail(item['id']),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                    color: Color(0xff008596),
                                  ),
                                  foregroundColor: const Color(0xff007484),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                ),
                                child: const Text('Lihat Detail'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    ],
  );
}

Widget payment(Json i) => i['paid']
    ? marker('Lunas', const Color(0xff13753c))
    : marker('Belum lunas', const Color(0xff9a5b00));

class Detail extends StatefulWidget {
  final Api api;
  final List<String> states;
  final int id;
  const Detail(this.api, this.states, this.id, {super.key});
  @override
  State<Detail> createState() => _DetailState();
}

class _DetailState extends State<Detail> {
  late Future<Json> future = widget.api.call('/items/${widget.id}');
  bool deleting = false;
  Future<void> remove() async {
    if (!await confirm(
          context,
          'Hapus pesanan?',
          '${code(widget.id)} akan dihapus permanen.',
          'Hapus',
        ) ||
        !mounted)
      return;
    setState(() => deleting = true);
    try {
      await widget.api.call('/items/${widget.id}', method: 'DELETE');
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        toast(context, '$e');
        setState(() => deleting = false);
      }
    }
  }

  Widget line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(child: txt(label, 14, medium, grey)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: bold),
          ),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail Transaksi')),
    body: FutureBuilder<Json>(
      future: future,
      builder: (context, snap) {
        if (snap.hasError)
          return retry(
            snap.error!,
            () =>
                setState(() => future = widget.api.call('/items/${widget.id}')),
          );
        if (!snap.hasData)
          return const Center(child: CircularProgressIndicator());
        final i = snap.requireData;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            box(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [txt(code(i['id']), 16, bold, red), payment(i)],
                  ),
                  gap(16),
                  txt(i['customer'], 22, bold),
                  gap(8),
                  txt(
                    i['status'],
                    15,
                    bold,
                    colors[widget.states.indexOf(i['status'])],
                  ),
                  const Divider(height: 30),
                  line('Dibuat', stamp(i['created'])),
                  line('Estimasi diambil', stamp(i['due'])),
                  line(i['service'], "${i['quantity']} × ${money(i['price'])}"),
                  const Divider(height: 25),
                  line('Total', money(i['price'] * i['quantity'])),
                  gap(10),
                  Center(
                    child: QrImageView(
                      data: code(widget.id),
                      size: 128,
                      backgroundColor: white,
                    ),
                  ),
                  Center(child: txt('QR nota pesanan', 13, medium, grey)),
                ],
              ),
            ),
            gap(16),
            FilledButton.icon(
              onPressed: deleting ? null : () => Navigator.pop(context, i),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Ubah Pesanan'),
            ),
            gap(8),
            TextButton.icon(
              onPressed: deleting ? null : remove,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Hapus Pesanan'),
            ),
          ],
        );
      },
    ),
  );
}
