part of 'main.dart';

class OperationsPage extends StatefulWidget {
  final Api api;
  final String kind;
  final void Function(String) openOrders;
  const OperationsPage(this.api, this.kind, this.openOrders, {super.key});
  @override
  State<OperationsPage> createState() => _OperationsPageState();
}

class _OperationsPageState extends State<OperationsPage> {
  late Future<Json> future = fetch();
  bool get employees => widget.kind == 'employees';
  bool get expenses => widget.kind == 'expenses';
  bool get customers => widget.kind == 'customers';
  bool get editable => employees || expenses;
  String get title => employees
      ? 'Karyawan'
      : expenses
      ? 'Pengeluaran'
      : customers
      ? 'Pelanggan'
      : 'Layanan';
  String get illustration => employees
      ? 'team'
      : expenses
      ? 'expense'
      : customers
      ? 'customer'
      : 'service';
  Future<Json> fetch() => widget.api.call('/${widget.kind}');
  void refresh() => setState(() => future = fetch());
  Future<void> edit([Json? item]) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OperationForm(widget.api, widget.kind, item),
      ),
    );
    if (result == true && mounted) {
      refresh();
      toast(context, item == null ? 'Data ditambahkan' : 'Perubahan disimpan');
    }
  }

  Future<void> remove(Json item) async {
    if (!await confirm(
          context,
          'Hapus data?',
          employees
              ? 'Data karyawan ini akan dihapus.'
              : 'Pengeluaran ini akan dihapus.',
          'Hapus',
        ) ||
        !mounted)
      return;
    try {
      await widget.api.call('/${widget.kind}/${item['id']}', method: 'DELETE');
      if (mounted) {
        refresh();
        toast(context, 'Data berhasil dihapus');
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title),
      actions: [
        if (editable)
          IconButton(
            tooltip: 'Tambah $title',
            onPressed: () => edit(),
            icon: const Icon(Icons.add_circle_outline),
          ),
        gap(6),
      ],
    ),
    floatingActionButton: editable
        ? FloatingActionButton.extended(
            onPressed: () => edit(),
            backgroundColor: red,
            foregroundColor: white,
            icon: const Icon(Icons.add),
            label: Text('Tambah $title'),
          )
        : null,
    body: FutureBuilder<Json>(
      future: future,
      builder: (context, snap) {
        if (snap.hasError) return retry(snap.error!, refresh);
        if (!snap.hasData)
          return const Center(child: CircularProgressIndicator());
        final data = snap.requireData;
        final items = List<Json>.from(data[widget.kind]);
        return RefreshIndicator(
          onRefresh: () async => refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              box(
                Row(
                  children: [
                    art(illustration, 66),
                    gap(14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          txt(title, 20, bold),
                          gap(4),
                          txt(
                            employees
                                ? '${items.length} karyawan'
                                : expenses
                                ? 'Total ${money(data['total'])}'
                                : customers
                                ? '${items.length} pelanggan dari transaksi'
                                : 'Pilihan layanan untuk pesanan',
                            13,
                            medium,
                            grey,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              gap(16),
              if (items.isEmpty)
                box(
                  Column(
                    children: [
                      gap(8),
                      art('empty', 105),
                      gap(8),
                      txt('Belum ada data $title', 17, bold),
                      gap(6),
                      txt(
                        editable
                            ? 'Tambahkan data untuk mulai mencatat.'
                            : 'Data akan muncul setelah ada transaksi.',
                        13,
                        medium,
                        grey,
                      ),
                      gap(8),
                    ],
                  ),
                )
              else
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: box(
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: const Color(0xffffeded),
                            child: art(
                              employees
                                  ? 'team'
                                  : expenses
                                  ? 'expense'
                                  : customers
                                  ? 'customer'
                                  : switch (item['name']) {
                                      'Cuci setrika' => 'service_wash',
                                      'Cuci kering' => 'service_dry',
                                      'Setrika' => 'service_iron',
                                      'Bed cover' => 'service_bed',
                                      'Sepatu' => 'service_shoes',
                                      _ => 'service',
                                    },
                              30,
                            ),
                          ),
                          gap(12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                txt(
                                  employees || customers || !editable
                                      ? item['name']
                                      : item['description'],
                                  16,
                                  bold,
                                ),
                                gap(4),
                                txt(
                                  employees
                                      ? '${item['position']}${item['phone'] == '' ? '' : ' • ${item['phone']}'}'
                                      : expenses
                                      ? stamp(item['created'])
                                      : '${item['count']} transaksi • ${money(item['total'])}',
                                  13,
                                  medium,
                                  grey,
                                ),
                              ],
                            ),
                          ),
                          if (expenses)
                            Flexible(
                              child: Text(
                                money(item['amount']),
                                style: const TextStyle(
                                  color: red,
                                  fontWeight: bold,
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          if (editable)
                            PopupMenuButton<String>(
                              tooltip: 'Pilihan',
                              onSelected: (choice) =>
                                  choice == 'edit' ? edit(item) : remove(item),
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Ubah'),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Hapus'),
                                ),
                              ],
                            )
                          else
                            IconButton(
                              tooltip: 'Lihat transaksi',
                              onPressed: () {
                                Navigator.pop(context);
                                widget.openOrders(item['name']);
                              },
                              icon: const Icon(
                                Icons.chevron_right,
                                color: grey,
                              ),
                            ),
                        ],
                      ),
                      pad: 14,
                    ),
                  ),
              if (!editable) ...[
                gap(8),
                txt(
                  'Ketuk baris untuk melihat transaksi terkait.',
                  13,
                  medium,
                  grey,
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

class OperationForm extends StatefulWidget {
  final Api api;
  final String kind;
  final Json? item;
  const OperationForm(this.api, this.kind, this.item, {super.key});
  @override
  State<OperationForm> createState() => _OperationFormState();
}

class _OperationFormState extends State<OperationForm> {
  final form = GlobalKey<FormState>();
  bool get employees => widget.kind == 'employees';
  late final first = TextEditingController(
    text: widget.item?[employees ? 'name' : 'description'] ?? '',
  );
  late final second = TextEditingController(
    text: widget.item?[employees ? 'position' : 'amount']?.toString() ?? '',
  );
  late final phone = TextEditingController(text: widget.item?['phone'] ?? '');
  bool busy = false;
  @override
  void dispose() {
    first.dispose();
    second.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final body = employees
          ? <String, dynamic>{
              'name': first.text.trim(),
              'position': second.text.trim(),
              'phone': phone.text.trim(),
            }
          : <String, dynamic>{
              'description': first.text.trim(),
              'amount': int.parse(second.text),
            };
      await widget.api.call(
        '/${widget.kind}${widget.item == null ? '' : '/${widget.item!['id']}'}',
        method: widget.item == null ? 'POST' : 'PUT',
        body: body,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String? valid(String? s, int max) =>
      s!.trim().length < 2 || s.trim().length > max
      ? 'Gunakan 2–$max karakter.'
      : null;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        '${widget.item == null ? 'Tambah' : 'Ubah'} ${employees ? 'Karyawan' : 'Pengeluaran'}',
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        box(
          Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                txt(
                  employees ? 'Informasi karyawan' : 'Catat pengeluaran',
                  20,
                  bold,
                ),
                gap(8),
                txt('Data tersimpan di outlet Anda.', 13, medium, grey),
                gap(20),
                TextFormField(
                  controller: first,
                  validator: (v) => valid(v, 100),
                  decoration: InputDecoration(
                    labelText: employees ? 'Nama karyawan' : 'Keterangan',
                    prefixIcon: Icon(
                      employees
                          ? Icons.person_outline
                          : Icons.receipt_long_outlined,
                    ),
                  ),
                ),
                gap(16),
                TextFormField(
                  controller: second,
                  keyboardType: employees
                      ? TextInputType.text
                      : TextInputType.number,
                  inputFormatters: employees
                      ? []
                      : [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    if (employees) return valid(v, 60);
                    final n = int.tryParse(v ?? '') ?? 0;
                    return n < 1 || n > 100000000
                        ? 'Masukkan Rp1–Rp100.000.000.'
                        : null;
                  },
                  decoration: InputDecoration(
                    labelText: employees ? 'Posisi' : 'Jumlah (Rp)',
                    prefixIcon: Icon(
                      employees
                          ? Icons.badge_outlined
                          : Icons.payments_outlined,
                    ),
                  ),
                ),
                gap(16),
                if (employees) ...[
                  TextFormField(
                    controller: phone,
                    maxLength: 30,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor telepon (opsional)',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  gap(10),
                ],
                FilledButton(
                  onPressed: busy ? null : save,
                  child: Text(busy ? 'Menyimpan…' : 'Simpan'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
