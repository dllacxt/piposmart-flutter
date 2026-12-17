part of 'main.dart';

class Editor extends StatefulWidget {
  final Api api;
  final Json data;
  final Json? item;
  const Editor(this.api, this.data, this.item, {super.key});
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  final form = GlobalKey<FormState>();
  Json? get item => widget.item;
  late final name = TextEditingController(text: item?['customer'] ?? '');
  late final quantity = TextEditingController(
    text: "${item?['quantity'] ?? 1}",
  );
  late final price = TextEditingController(text: "${item?['price'] ?? ''}");
  late String status = item?['status'] ?? widget.data['states'].first;
  late String service = item?['service'] ?? widget.data['services'].first;
  late bool paid = item?['paid'] ?? false;
  late DateTime due = item == null
      ? DateTime.now().add(const Duration(days: 2))
      : date(item!['due']);
  bool saving = false;
  @override
  void dispose() {
    name.dispose();
    quantity.dispose();
    price.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    final day = await showDatePicker(
      context: context,
      initialDate: due,
      firstDate: DateTime(2000),
      lastDate: DateTime(2099, 12, 31),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(due),
    );
    if (time != null && mounted)
      setState(
        () => due = DateTime(
          day.year,
          day.month,
          day.day,
          time.hour,
          time.minute,
        ),
      );
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await widget.api.call(
        item == null ? '/items' : "/items/${item!['id']}",
        method: item == null ? 'POST' : 'PUT',
        body: {
          'customer': name.text.trim(),
          'service': service,
          'status': status,
          'paid': paid,
          'quantity': int.parse(quantity.text),
          'price': int.parse(price.text),
          'due': due.millisecondsSinceEpoch ~/ 1000,
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        toast(context, '$e');
        setState(() => saving = false);
      }
    }
  }

  Widget options(
    String label,
    String key,
    String selected,
    ValueChanged<String> change,
  ) => DropdownButtonFormField<String>(
    initialValue: selected,
    decoration: InputDecoration(labelText: label),
    items: [
      for (String s in widget.data[key])
        DropdownMenuItem(value: s, child: Text(s)),
    ],
    onChanged: (s) => setState(() => change(s!)),
  );
  Widget number(String label, TextEditingController control, int max) =>
      TextFormField(
        controller: control,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
        validator: (v) {
          final n = int.tryParse(v!) ?? 0;
          return n >= 1 && n <= max ? null : '1 – $max';
        },
      );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(item == null ? 'Tambah Pesanan' : 'Ubah Pesanan'),
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            box(
              Column(
                children: [
                  gap(6),
                  TextFormField(
                    controller: name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama pelanggan',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) =>
                        v!.trim().length < 2 || v.trim().length > 80
                        ? 'Gunakan 2–80 karakter.'
                        : null,
                  ),
                  gap(17),
                  options('Layanan', 'services', service, (s) => service = s),
                  gap(17),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: number('Jumlah', quantity, 999)),
                      gap(12),
                      Expanded(
                        flex: 3,
                        child: number('Harga satuan (Rp)', price, 10000000),
                      ),
                    ],
                  ),
                  gap(17),
                  options(
                    'Status pesanan',
                    'states',
                    status,
                    (s) => status = s,
                  ),
                  gap(17),
                  InkWell(
                    onTap: pick,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Estimasi diambil',
                        suffixIcon: Icon(Icons.calendar_today_outlined),
                      ),
                      child: Text(stamp(due.millisecondsSinceEpoch ~/ 1000)),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Sudah lunas'),
                    value: paid,
                    onChanged: (v) => setState(() => paid = v),
                  ),
                  const Divider(),
                  gap(8),
                  Row(
                    children: [
                      txt('Total', 16, bold),
                      gap(14),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            child: txt(
                              money(
                                (int.tryParse(price.text) ?? 0) *
                                    (int.tryParse(quantity.text) ?? 0),
                              ),
                              20,
                              bold,
                              red,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            gap(18),
            FilledButton(
              onPressed: saving ? null : save,
              child: Text(
                saving
                    ? 'Menyimpan…'
                    : item == null
                    ? 'Simpan Pesanan'
                    : 'Simpan Perubahan',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
