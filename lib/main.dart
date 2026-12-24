
import 'package:flutter/material.dart';

void main() {
  runApp(const ShoeCleanApp());
}

// WARNA APLIKASI
const Color primaryColor = Color(0xFF1769AA);
const Color backgroundColor = Color(0xFFF4F7FB);

// MODEL LAYANAN
class ShoeService {
  final String name;
  final String description;
  final int price;
  final String image;

  const ShoeService({
    required this.name,
    required this.description,
    required this.price,
    required this.image,
  });
}

class ShoeCleanApp extends StatelessWidget {
  const ShoeCleanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ShoeClean POS',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: backgroundColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
        ),
        fontFamily: 'Arial',
      ),
      home: const MainPage(),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int selectedMenu = 0;

  final TextEditingController nameController =
      TextEditingController();

  final TextEditingController phoneController =
      TextEditingController();

  final TextEditingController quantityController =
      TextEditingController(text: '1');

  final List<ShoeService> services = [
    const ShoeService(
      name: 'Fast Cleaning',
      description: 'Pembersihan ringan sepatu',
      price: 25000,
      image:
          'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=700',
    ),
    const ShoeService(
      name: 'Deep Cleaning',
      description: 'Pembersihan menyeluruh',
      price: 40000,
      image:
          'https://images.unsplash.com/photo-1600185365483-26d7a4cc7519?w=700',
    ),
    const ShoeService(
      name: 'Unyellowing',
      description: 'Perawatan bagian sol sepatu',
      price: 50000,
      image:
          'https://images.unsplash.com/photo-1552346154-21d32810aba3?w=700',
    ),
    const ShoeService(
      name: 'Premium Cleaning',
      description: 'Perawatan sepatu premium',
      price: 60000,
      image:
          'https://images.unsplash.com/photo-1549298916-b41d501d3772?w=700',
    ),
  ];

  int selectedService = 0;
  String paymentMethod = 'Cash';

  List<Map<String, dynamic>> transactions = [];

  int get quantity =>
      int.tryParse(quantityController.text) ?? 0;

  int get totalPrice =>
      services[selectedService].price * quantity;

  int get totalIncome {
    return transactions.fold(
      0,
      (sum, item) => sum + (item['total'] as int),
    );
  }

  int get activeOrders {
    return transactions.where(
      (item) => item['status'] != 'Selesai',
    ).length;
  }

  String formatRupiah(int number) {
    return 'Rp ${number.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    )}';
  }

  void saveTransaction() {
    final name = nameController.text.trim();
    final phone = phoneController.text.trim();

    if (name.isEmpty || phone.isEmpty || quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mohon lengkapi semua data transaksi!'),
        ),
      );
      return;
    }

    setState(() {
      transactions.insert(0, {
        'id': 'SC${DateTime.now().millisecondsSinceEpoch}',
        'name': name,
        'phone': phone,
        'service': services[selectedService].name,
        'quantity': quantity,
        'total': totalPrice,
        'payment': paymentMethod,
        'status': 'Diproses',
        'date': DateTime.now(),
      });

      nameController.clear();
      phoneController.clear();
      quantityController.text = '1';
      selectedService = 0;
      paymentMethod = 'Cash';

      selectedMenu = 2;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Transaksi berhasil ditambahkan!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboardPage(),
      servicesPage(),
      transactionPage(),
      historyPage(),
      reportPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            const Icon(
              Icons.cleaning_services,
              color: primaryColor,
            ),
            const SizedBox(width: 10),
            const Text(
              'ShoeClean',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
          ],
        ),
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(
              backgroundColor: Color(0xFFE3F2FD),
              child: Icon(
                Icons.person,
                color: primaryColor,
              ),
            ),
          ),
        ],
      ),

      body: SafeArea(
        child: IndexedStack(
          index: selectedMenu,
          children: pages,
        ),
      ),

      bottomNavigationBar: NavigationBar(
  selectedIndex: selectedMenu,
  backgroundColor: Colors.white,
  onDestinationSelected: (index) {
    setState(() {
      selectedMenu = index;
    });
  },
  destinations: const [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      label: 'Dashboard',
    ),
    NavigationDestination(
      icon: Icon(Icons.shopping_bag_outlined),
      label: 'Layanan',
    ),
    NavigationDestination(
      icon: Icon(Icons.point_of_sale_outlined),
      label: 'Kasir',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      label: 'Riwayat',
    ),
    NavigationDestination(
      icon: Icon(Icons.bar_chart_outlined),
      label: 'Laporan',
          ),
        ],
      ),
    );
  }

  // DASHBOARD
  Widget dashboardPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dashboard',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Selamat datang di ShoeClean POS!',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),

          // BANNER
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF1769AA),
                  Color(0xFF45A5E8),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SNEAKER CARE SPECIALIST',
                  style: TextStyle(
                    color: Colors.white70,
                    letterSpacing: 1.5,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Make Your Shoes\nLook Brand New!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                ElevatedButton(
                  onPressed: () {
                    setState(() => selectedMenu = 2);
                  },
                  child: const Text('Buat Transaksi'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          const Text(
            'Ringkasan Bisnis',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              statisticCard(
                'Pendapatan',
                formatRupiah(totalIncome),
                Icons.payments,
                Colors.green,
              ),
              statisticCard(
                'Transaksi',
                '${transactions.length}',
                Icons.receipt_long,
                Colors.blue,
              ),
              statisticCard(
                'Pesanan Aktif',
                '$activeOrders',
                Icons.local_laundry_service,
                Colors.orange,
              ),
              statisticCard(
                'Layanan',
                '${services.length}',
                Icons.cleaning_services,
                Colors.purple,
              ),
            ],
          ),

          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Layanan Populer',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() => selectedMenu = 1);
                },
                child: const Text('Lihat Semua'),
              ),
            ],
          ),

          const SizedBox(height: 10),

          SizedBox(
            height: 190,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: services.length,
              itemBuilder: (context, index) {
                return serviceCard(services[index], index);
              },
            ),
          ),
        ],
      ),
    );
  }

  // KARTU STATISTIK

Widget statisticCard(
  String title,
  String value,
  IconData icon,
  Color color,
) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 27),
        const SizedBox(height: 12),
        Text(
          value,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 12,
          ),
        ),
      ],
    ),
  );
}


  // KARTU LAYANAN DENGAN GAMBAR
  Widget serviceCard(ShoeService service, int index) {
    return Container(
      width: 205,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Image.network(
              service.image,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.blue.shade50,
                  child: const Center(
                    child: Icon(
                      Icons.image_not_supported,
                      size: 40,
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatRupiah(service.price),
                  style: const TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // HALAMAN LAYANAN
  Widget servicesPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daftar Layanan',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Pilih perawatan terbaik untuk sepatu pelanggan.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),

          ...List.generate(services.length, (index) {
            final service = services[index];

            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 16),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.network(
                    service.image,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 180,
                        color: Colors.blue.shade50,
                        child: const Icon(Icons.image, size: 50),
                      );
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          service.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(service.description),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              formatRupiah(service.price),
                              style: const TextStyle(
                                color: primaryColor,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  selectedService = index;
                                  selectedMenu = 2;
                                });
                              },
                              child: const Text('Pilih Layanan'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // HALAMAN KASIR
  Widget transactionPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kasir / Transaksi',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          const Text('Nama Pelanggan'),
          const SizedBox(height: 7),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              hintText: 'Masukkan nama pelanggan',
              prefixIcon: Icon(Icons.person),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 16),

          const Text('Nomor Telepon'),
          const SizedBox(height: 7),
          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              hintText: '08xxxxxxxxxx',
              prefixIcon: Icon(Icons.phone),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Pilih Jenis Layanan',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 10),

          ...List.generate(services.length, (index) {
            return Card(
              color: Colors.white,
              child: RadioListTile<int>(
                value: index,
                groupValue: selectedService,
                onChanged: (value) {
                  setState(() => selectedService = value!);
                },
                title: Text(services[index].name),
                subtitle: Text(
                  formatRupiah(services[index].price),
                ),
                activeColor: primaryColor,
              ),
            );
          }),

          const SizedBox(height: 15),

          const Text('Jumlah Sepatu'),
          const SizedBox(height: 7),

          TextField(
            controller: quantityController,
            keyboardType: TextInputType.number,
            onChanged: (value) => setState(() {}),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.shopping_bag),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 16),

          const Text('Metode Pembayaran'),
          const SizedBox(height: 7),

          DropdownButtonFormField<String>(
            value: paymentMethod,
            decoration: const InputDecoration(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(),
            ),
            items: ['Cash', 'Transfer', 'QRIS']
                .map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: Text(value),
                  ),
                )
                .toList(),
            onChanged: (value) {
              setState(() => paymentMethod = value!);
            },
          ),

          const SizedBox(height: 22),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Text(
                  'TOTAL PEMBAYARAN',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 10),
                Text(
                  formatRupiah(totalPrice),
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${services[selectedService].name} x $quantity',
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: saveTransaction,
              icon: const Icon(Icons.save),
              label: const Text('Simpan Transaksi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }


  // DETAIL TRANSAKSI DAN STRUK
  void showTransactionDetail(Map<String, dynamic> item) {
    final DateTime date = item['date'] as DateTime;

    String twoDigits(int value) =>
        value.toString().padLeft(2, '0');

    final String tanggal =
        '${twoDigits(date.day)}/'
        '${twoDigits(date.month)}/'
        '${date.year}';

    final String waktu =
        '${twoDigits(date.hour)}:'
        '${twoDigits(date.minute)}';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Center(
            child: Column(
              children: [
                Icon(
                  Icons.cleaning_services,
                  color: primaryColor,
                  size: 38,
                ),
                SizedBox(height: 8),
                Text(
                  'SHOECLEAN',
                  style: TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'BUKTI PEMBAYARAN',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),

                receiptRow('No. Transaksi', item['id']),
                receiptRow('Tanggal', tanggal),
                receiptRow('Waktu', waktu),

                const Divider(),

                receiptRow('Pelanggan', item['name']),
                receiptRow('No. Telepon', item['phone']),
                receiptRow('Layanan', item['service']),
                receiptRow(
                  'Jumlah Sepatu',
                  '${item['quantity']} pasang',
                ),
                receiptRow('Pembayaran', item['payment']),

                const Divider(),

                receiptRow(
                  'Status',
                  item['status'],
                ),

                const SizedBox(height: 15),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'TOTAL PEMBAYARAN',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        formatRupiah(item['total']),
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 15),

                const Center(
                  child: Text(
                    'Terima kasih telah menggunakan\n'
                    'layanan ShoeClean!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  // BARIS INFORMASI STRUK
  Widget receiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }


  // RIWAYAT TRANSAKSI
  Widget historyPage() {
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Riwayat Transaksi',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 15),

          Expanded(
            child: transactions.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada transaksi.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: transactions.length,
                    itemBuilder: (context, index) {
                      final item = transactions[index];

                      return Card(
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Text(
      formatRupiah(item['total']),
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: primaryColor,
      ),
    ),

    Row(
      children: [
        IconButton(
          tooltip: 'Lihat detail dan struk',
          icon: const Icon(
            Icons.receipt_long,
            color: primaryColor,
          ),
          onPressed: () {
            showTransactionDetail(item);
          },
        ),

        PopupMenuButton<String>(
          onSelected: (value) {
            setState(() {
              item['status'] = value;
            });
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'Diproses',
              child: Text('Diproses'),
            ),
            const PopupMenuItem(
              value: 'Selesai',
              child: Text('Selesai'),
            ),
            const PopupMenuItem(
              value: 'Diambil',
              child: Text('Diambil'),
            ),
          ],
          child: const Icon(Icons.more_vert),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // LABEL STATUS
  Widget statusBadge(String status) {
    Color color = Colors.orange;

    if (status == 'Selesai') {
      color = Colors.green;
    } else if (status == 'Diambil') {
      color = Colors.blue;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // LAPORAN
  Widget reportPage() {
    final completed = transactions.where(
      (item) => item['status'] == 'Selesai' ||
          item['status'] == 'Diambil',
    ).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Laporan Penjualan',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          statisticCard(
            'Total Pendapatan',
            formatRupiah(totalIncome),
            Icons.payments,
            Colors.green,
          ),

          const SizedBox(height: 12),

          statisticCard(
            'Total Transaksi',
            '${transactions.length}',
            Icons.receipt,
            Colors.blue,
          ),

          const SizedBox(height: 12),

          statisticCard(
            'Pesanan Selesai / Diambil',
            '$completed',
            Icons.check_circle,
            Colors.orange,
          ),

          const SizedBox(height: 20),

          const Text(
            'Ringkasan Layanan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          ...services.map((service) {
            final count = transactions.where(
              (item) => item['service'] == service.name,
            ).length;

            return Card(
              color: Colors.white,
              child: ListTile(
                title: Text(service.name),
                subtitle: Text(
                  '${formatRupiah(service.price)} per sepatu',
                ),
                trailing: Text(
                  '$count Pesanan',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
