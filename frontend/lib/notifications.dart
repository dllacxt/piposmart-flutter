part of 'main.dart';

class NotificationsPage extends StatefulWidget {
  final Api api;
  final Future<void> Function(int) openDetail;
  const NotificationsPage(this.api, this.openDetail, {super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  int page = 1;
  late Future<Json> future = fetch();

  Future<Json> fetch() => widget.api.call(
    '/items',
    query: {'page': '$page', 'filter': 'late', 'sort': 'due'},
  );

  void load([int next = 1]) {
    setState(() {
      page = next;
      future = fetch();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notifikasi')),
    body: FutureBuilder<Json>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) return retry(snapshot.error!, () => load(page));
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final data = snapshot.requireData;
        final items = List<Json>.from(data['items']);
        return RefreshIndicator(
          onRefresh: () async {
            final result = fetch();
            setState(() => future = result);
            await result;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
            children: [
              box(
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color(0xffffe9e9),
                      child: Icon(
                        Icons.notifications_active_outlined,
                        color: red,
                      ),
                    ),
                    gap(12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          txt('Pantau pesanan', 18, bold),
                          gap(3),
                          txt(
                            '${data['total']} pesanan melewati estimasi',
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
              gap(20),
              txt('Perlu perhatian', 16, bold),
              gap(5),
              txt(
                'Diperbarui dari status dan estimasi pesanan outlet.',
                13,
                medium,
                grey,
              ),
              gap(14),
              if (items.isEmpty)
                box(
                  Column(
                    children: [
                      gap(14),
                      const Icon(
                        Icons.notifications_none_rounded,
                        size: 56,
                        color: grey,
                      ),
                      gap(12),
                      txt('Belum ada notifikasi', 17, bold),
                      gap(6),
                      const Text(
                        'Tidak ada pesanan yang melewati estimasi saat ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: grey),
                      ),
                      gap(14),
                    ],
                  ),
                )
              else
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: box(
                      InkWell(
                        onTap: () async {
                          Navigator.pop(context);
                          await widget.openDetail(item['id']);
                        },
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const CircleAvatar(
                              backgroundColor: Color(0xffffe9e9),
                              child: Icon(Icons.schedule_rounded, color: red),
                            ),
                            gap(12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: txt(
                                          'Pesanan terlambat',
                                          15,
                                          bold,
                                        ),
                                      ),
                                      const Icon(
                                        Icons.chevron_right,
                                        color: grey,
                                      ),
                                    ],
                                  ),
                                  gap(4),
                                  txt(
                                    '${code(item['id'])} • ${item['customer']}',
                                    14,
                                    medium,
                                  ),
                                  gap(5),
                                  txt(
                                    'Estimasi ${stamp(item['due'])}',
                                    12,
                                    medium,
                                    grey,
                                  ),
                                  gap(8),
                                  marker(
                                    item['status'],
                                    colors[[
                                      'Diterima',
                                      'Diproses',
                                      'Siap diambil',
                                      'Selesai',
                                    ].indexOf(item['status'])],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      pad: 14,
                    ),
                  ),
              if (data['pages'] > 1)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Halaman sebelumnya',
                      onPressed: page > 1 ? () => load(page - 1) : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text('$page / ${data['pages']}'),
                    IconButton(
                      tooltip: 'Halaman berikutnya',
                      onPressed: page < data['pages']
                          ? () => load(page + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    ),
  );
}
