import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ShoeCleanApp());
}

// WARNA APLIKASI
const Color primaryColor = Color(0xFF1769AA);
const Color backgroundColor = Color(0xFFF4F7FB);
const Color whatsappColor = Color(0xFF25D366);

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
  bool isSaving = false;

  final CollectionReference<Map<String, dynamic>> transactionsRef =
      FirebaseFirestore.instance.collection('transactions');

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController quantityController =
      TextEditingController(text: '1');
  final TextEditingController searchController = TextEditingController();

  String searchQuery = '';
  String selectedStatusFilter = 'Semua';
  String selectedReportPeriod = 'Semua';

  final List<ShoeService> services = const [
    ShoeService(
      name: 'Fast Cleaning',
      description: 'Pembersihan ringan sepatu',
      price: 25000,
      image:
          'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=700',
    ),
    ShoeService(
      name: 'Deep Cleaning',
      description: 'Pembersihan menyeluruh',
      price: 40000,
      image:
          'https://images.unsplash.com/photo-1600185365483-26d7a4cc7519?w=700',
    ),
    ShoeService(
      name: 'Unyellowing',
      description: 'Perawatan bagian sol sepatu',
      price: 50000,
      image:
          'https://images.unsplash.com/photo-1552346154-21d32810aba3?w=700',
    ),
    ShoeService(
      name: 'Premium Cleaning',
      description: 'Perawatan sepatu premium',
      price: 60000,
      image:
          'https://images.unsplash.com/photo-1549298916-b41d501d3772?w=700',
    ),
  ];

  int selectedService = 0;
  String paymentMethod = 'Cash';

  int get quantity => int.tryParse(quantityController.text) ?? 0;

  int get totalPrice => services[selectedService].price * quantity;

  int calculateTotalIncome(List<Map<String, dynamic>> transactions) {
    return transactions.fold<int>(
      0,
      (sum, item) => sum + ((item['total'] as num?)?.toInt() ?? 0),
    );
  }

  int countActiveOrders(List<Map<String, dynamic>> transactions) {
    return transactions
        .where(
          (item) =>
              item['status'] != 'Selesai' && item['status'] != 'Diambil',
        )
        .length;
  }

  List<Map<String, dynamic>> filterTransactions(
    List<Map<String, dynamic>> transactions,
  ) {
    final query = searchQuery.trim().toLowerCase();

    return transactions.where((item) {
      final status = (item['status'] ?? 'Diproses').toString();
      final matchesStatus =
          selectedStatusFilter == 'Semua' || status == selectedStatusFilter;

      if (!matchesStatus) return false;
      if (query.isEmpty) return true;

      final id = '${item['id'] ?? ''}'.toLowerCase();
      final name = '${item['name'] ?? ''}'.toLowerCase();
      final phone = '${item['phone'] ?? ''}'.toLowerCase();
      final service = '${item['service'] ?? ''}'.toLowerCase();

      return id.contains(query) ||
          name.contains(query) ||
          phone.contains(query) ||
          service.contains(query);
    }).toList();
  }

  List<Map<String, dynamic>> filterByReportPeriod(
    List<Map<String, dynamic>> transactions,
  ) {
    if (selectedReportPeriod == 'Semua') return transactions;

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    return transactions.where((item) {
      final date = parseDate(item['date'] ?? item['createdAt']);
      if (selectedReportPeriod == 'Hari Ini') {
        return !date.isBefore(todayStart);
      }
      if (selectedReportPeriod == '7 Hari') {
        final sevenDaysAgo = todayStart.subtract(const Duration(days: 6));
        return !date.isBefore(sevenDaysAgo);
      }
      if (selectedReportPeriod == 'Bulan Ini') {
        return date.year == now.year && date.month == now.month;
      }
      return true;
    }).toList();
  }

  DateTime parseDate(dynamic rawDate) {
    if (rawDate is Timestamp) {
      return rawDate.toDate();
    }
    if (rawDate is DateTime) {
      return rawDate;
    }
    if (rawDate is String) {
      return DateTime.tryParse(rawDate) ?? DateTime.now();
    }
    return DateTime.now();
  }

  String formatRupiah(int number) {
    return 'Rp ${number.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    )}';
  }

  String twoDigits(int value) => value.toString().padLeft(2, '0');

  String formatDateShort(DateTime date) {
    return '${twoDigits(date.day)}/${twoDigits(date.month)}/${date.year}';
  }

  // NORMALISASI NOMOR WHATSAPP INDONESIA
  String normalizePhoneForWhatsApp(String rawPhone) {
    var digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0')) {
      digits = '62${digits.substring(1)}';
    } else if (digits.startsWith('8')) {
      digits = '62$digits';
    }
    return digits;
  }

  Future<void> openWhatsAppMessage(
    Map<String, dynamic> item, {
    required bool isCompletedNotice,
  }) async {
    final rawPhone = '${item['phone'] ?? ''}';
    final waPhone = normalizePhoneForWhatsApp(rawPhone);

    if (waPhone.length < 9) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nomor telepon pelanggan tidak valid untuk WhatsApp.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final DateTime date = parseDate(item['date'] ?? item['createdAt']);
    final String tanggal = formatDateShort(date);
    final String waktu = '${twoDigits(date.hour)}:${twoDigits(date.minute)}';
    final int total = (item['total'] as num?)?.toInt() ?? 0;

    final String message = isCompletedNotice
        ? '''
Halo Kak *${item['name'] ?? '-'}* 👋

Kabar baik! Sepatu Anda di *ShoeClean* sudah *SELESAI* dicuci dan siap diambil.

No. Transaksi: ${item['id'] ?? '-'}
Layanan: ${item['service'] ?? '-'} (${item['quantity'] ?? 0} pasang)
Total: *${formatRupiah(total)}*
Pembayaran: ${item['payment'] ?? '-'}

Silakan datang ke outlet kami untuk pengambilan. Terima kasih telah mempercayakan sepatu Anda kepada ShoeClean! 👟✨'''
        : '''
*SHOECLEAN - BUKTI PEMBAYARAN*
------------------------------
No. Transaksi : ${item['id'] ?? '-'}
Tanggal       : $tanggal $waktu
Pelanggan     : ${item['name'] ?? '-'}
No. Telepon   : ${item['phone'] ?? '-'}
Layanan       : ${item['service'] ?? '-'}
Jumlah Sepatu : ${item['quantity'] ?? 0} pasang
Pembayaran    : ${item['payment'] ?? '-'}
Status        : ${item['status'] ?? 'Diproses'}
------------------------------
*TOTAL: ${formatRupiah(total)}*

Terima kasih telah menggunakan layanan ShoeClean! 👟''';

    final uri = Uri.parse(
      'https://wa.me/$waPhone?text=${Uri.encodeComponent(message)}',
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka WhatsApp.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka WhatsApp: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // GENERATOR STRUK PDF (80mm Thermal)
  Future<pw.Document> buildReceiptPdf(Map<String, dynamic> item) async {
    final pdf = pw.Document();
    final DateTime date = parseDate(item['date'] ?? item['createdAt']);
    final int total = (item['total'] as num?)?.toInt() ?? 0;

    final String tanggal = formatDateShort(date);
    final String waktu = '${twoDigits(date.hour)}:${twoDigits(date.minute)}';

    pw.Widget pdfRow(String label, String value) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Text(
                label,
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Flexible(
              child: pw.Text(
                value,
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(14),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  'SHOECLEAN',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('#1769AA'),
                  ),
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Center(
                child: pw.Text(
                  'BUKTI PEMBAYARAN',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 0.7),
              pdfRow('No. Transaksi', '${item['id'] ?? '-'}'),
              pdfRow('Tanggal', tanggal),
              pdfRow('Waktu', waktu),
              pw.Divider(thickness: 0.7),
              pdfRow('Pelanggan', '${item['name'] ?? '-'}'),
              pdfRow('No. Telepon', '${item['phone'] ?? '-'}'),
              pdfRow('Layanan', '${item['service'] ?? '-'}'),
              pdfRow('Jumlah Sepatu', '${item['quantity'] ?? 0} pasang'),
              pdfRow('Pembayaran', '${item['payment'] ?? '-'}'),
              pw.Divider(thickness: 0.7),
              pdfRow('Status', '${item['status'] ?? 'Diproses'}'),
              pw.SizedBox(height: 10),
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#E3F2FD'),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      'TOTAL PEMBAYARAN',
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      formatRupiah(total),
                      style: pw.TextStyle(
                        fontSize: 15,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#1769AA'),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Center(
                child: pw.Text(
                  'Terima kasih telah menggunakan\nlayanan ShoeClean!',
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey700,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf;
  }

  Future<void> printReceiptPdf(Map<String, dynamic> item) async {
    try {
      final pdf = await buildReceiptPdf(item);
      final id = '${item['id'] ?? 'ShoeClean'}';
      await Printing.layoutPdf(
        name: 'Struk_$id.pdf',
        onLayout: (PdfPageFormat format) async => pdf.save(),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mencetak PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> downloadReceiptPdf(Map<String, dynamic> item) async {
    try {
      final pdf = await buildReceiptPdf(item);
      final bytes = await pdf.save();
      final id = '${item['id'] ?? 'ShoeClean'}';
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'Struk_$id.pdf',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengunduh PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // GENERATOR LAPORAN PENJUALAN PDF (A4)
  Future<pw.Document> buildReportPdf(
    List<Map<String, dynamic>> transactions,
  ) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final totalIncome = calculateTotalIncome(transactions);
    final activeOrders = countActiveOrders(transactions);
    final completedOrders = transactions
        .where(
          (item) =>
              item['status'] == 'Selesai' || item['status'] == 'Diambil',
        )
        .length;

    final serviceRows = services.map((service) {
      final matched = transactions
          .where((item) => item['service'] == service.name)
          .toList();
      final serviceIncome = calculateTotalIncome(matched);
      return [
        service.name,
        formatRupiah(service.price),
        '${matched.length} pesanan',
        formatRupiah(serviceIncome),
      ];
    }).toList();

    final txRows = transactions.map((item) {
      final date = parseDate(item['date'] ?? item['createdAt']);
      final total = (item['total'] as num?)?.toInt() ?? 0;
      return [
        formatDateShort(date),
        '${item['name'] ?? '-'}',
        '${item['service'] ?? '-'}',
        '${item['quantity'] ?? 0}',
        '${item['payment'] ?? '-'}',
        '${item['status'] ?? 'Diproses'}',
        formatRupiah(total),
      ];
    }).toList();

    pw.Widget summaryBox(String label, String value) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: PdfColor.fromHex('#F4F7FB'),
            borderRadius: pw.BorderRadius.circular(6),
            border: pw.Border.all(color: PdfColor.fromHex('#D9E2EC')),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                label,
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey700,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                value,
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#1769AA'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context context) {
          return [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'SHOECLEAN POS',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#1769AA'),
                      ),
                    ),
                    pw.Text(
                      'Laporan Penjualan • Periode: $selectedReportPeriod',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  'Dicetak: ${formatDateShort(now)} ${twoDigits(now.hour)}:${twoDigits(now.minute)}',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 12),
            pw.Divider(thickness: 1, color: PdfColor.fromHex('#1769AA')),
            pw.SizedBox(height: 14),
            pw.Row(
              children: [
                summaryBox('Total Pendapatan', formatRupiah(totalIncome)),
                pw.SizedBox(width: 8),
                summaryBox('Total Transaksi', '${transactions.length}'),
                pw.SizedBox(width: 8),
                summaryBox('Pesanan Aktif', '$activeOrders'),
                pw.SizedBox(width: 8),
                summaryBox('Selesai / Diambil', '$completedOrders'),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Text(
              'Ringkasan per Layanan',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: const [
                'Layanan',
                'Harga Satuan',
                'Jumlah Order',
                'Pendapatan',
              ],
              data: serviceRows,
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#1769AA'),
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.all(6),
            ),
            pw.SizedBox(height: 20),
            pw.Text(
              'Daftar Transaksi',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 8),
            if (txRows.isEmpty)
              pw.Text(
                'Belum ada transaksi tercatat pada periode ini.',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey700,
                ),
              )
            else
              pw.TableHelper.fromTextArray(
                headers: const [
                  'Tanggal',
                  'Pelanggan',
                  'Layanan',
                  'Qty',
                  'Bayar',
                  'Status',
                  'Total',
                ],
                data: txRows,
                headerStyle: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
                headerDecoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#1769AA'),
                ),
                cellStyle: const pw.TextStyle(fontSize: 8.5),
                cellPadding: const pw.EdgeInsets.all(5),
              ),
          ];
        },
      ),
    );

    return pdf;
  }

  Future<void> exportReportPdf(
    List<Map<String, dynamic>> transactions, {
    required bool printPreview,
  }) async {
    try {
      final pdf = await buildReportPdf(transactions);
      final now = DateTime.now();
      final periodSlug =
          selectedReportPeriod.toLowerCase().replaceAll(' ', '_');
      final filename =
          'Laporan_ShoeClean_${periodSlug}_${now.year}-${twoDigits(now.month)}-${twoDigits(now.day)}.pdf';

      if (printPreview) {
        await Printing.layoutPdf(
          name: filename,
          onLayout: (PdfPageFormat format) async => pdf.save(),
        );
      } else {
        final bytes = await pdf.save();
        await Printing.sharePdf(
          bytes: bytes,
          filename: filename,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengekspor laporan PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> saveTransaction() async {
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

    final now = DateTime.now();
    final String transactionId = 'SC${now.millisecondsSinceEpoch}';

    setState(() {
      isSaving = true;
    });

    try {
      await transactionsRef.doc(transactionId).set({
        'id': transactionId,
        'name': name,
        'phone': phone,
        'service': services[selectedService].name,
        'quantity': quantity,
        'total': totalPrice,
        'payment': paymentMethod,
        'status': 'Diproses',
        'date': Timestamp.fromDate(now),
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        nameController.clear();
        phoneController.clear();
        quantityController.text = '1';
        selectedService = 0;
        paymentMethod = 'Cash';
        selectedMenu = 2;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaksi berhasil disimpan ke Firebase!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan transaksi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // DIALOG EDIT TRANSAKSI
  Future<void> showEditTransactionDialog(Map<String, dynamic> item) async {
    final docId = (item['docId'] ?? item['id'] ?? '').toString();
    final editName = TextEditingController(text: '${item['name'] ?? ''}');
    final editPhone = TextEditingController(text: '${item['phone'] ?? ''}');
    final editQty = TextEditingController(text: '${item['quantity'] ?? 1}');

    final currentServiceName = '${item['service'] ?? services.first.name}';
    int editServiceIndex = services.indexWhere(
      (s) => s.name == currentServiceName,
    );
    if (editServiceIndex < 0) editServiceIndex = 0;

    String editPayment = '${item['payment'] ?? 'Cash'}';
    if (!['Cash', 'Transfer', 'QRIS'].contains(editPayment)) {
      editPayment = 'Cash';
    }

    String editStatus = '${item['status'] ?? 'Diproses'}';
    if (!['Diproses', 'Selesai', 'Diambil'].contains(editStatus)) {
      editStatus = 'Diproses';
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final qty = int.tryParse(editQty.text) ?? 0;
            final total = services[editServiceIndex].price * qty;

            return AlertDialog(
              title: const Text('Edit Transaksi'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: editName,
                      decoration: const InputDecoration(
                        labelText: 'Nama Pelanggan',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: editPhone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Nomor Telepon',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      key: ValueKey('edit_service_$editServiceIndex'),
                      initialValue: editServiceIndex,
                      decoration: const InputDecoration(
                        labelText: 'Layanan',
                        border: OutlineInputBorder(),
                      ),
                      items: List.generate(services.length, (i) {
                        return DropdownMenuItem(
                          value: i,
                          child: Text(
                            '${services[i].name} (${formatRupiah(services[i].price)})',
                          ),
                        );
                      }),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            editServiceIndex = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: editQty,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Jumlah Sepatu',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: ValueKey('edit_payment_$editPayment'),
                      initialValue: editPayment,
                      decoration: const InputDecoration(
                        labelText: 'Metode Pembayaran',
                        border: OutlineInputBorder(),
                      ),
                      items: ['Cash', 'Transfer', 'QRIS']
                          .map(
                            (v) => DropdownMenuItem(value: v, child: Text(v)),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            editPayment = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: ValueKey('edit_status_$editStatus'),
                      initialValue: editStatus,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        border: OutlineInputBorder(),
                      ),
                      items: ['Diproses', 'Selesai', 'Diambil']
                          .map(
                            (v) => DropdownMenuItem(value: v, child: Text(v)),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            editStatus = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Total baru: ${formatRupiah(total)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final name = editName.text.trim();
                    final phone = editPhone.text.trim();
                    final parsedQty = int.tryParse(editQty.text) ?? 0;

                    if (name.isEmpty || phone.isEmpty || parsedQty <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Mohon lengkapi data yang valid.'),
                        ),
                      );
                      return;
                    }

                    final newTotal =
                        services[editServiceIndex].price * parsedQty;

                    try {
                      await transactionsRef.doc(docId).update({
                        'name': name,
                        'phone': phone,
                        'service': services[editServiceIndex].name,
                        'quantity': parsedQty,
                        'total': newTotal,
                        'payment': editPayment,
                        'status': editStatus,
                      });
                      if (!context.mounted) return;
                      Navigator.pop(context, true);
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Gagal memperbarui transaksi: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    editName.dispose();
    editPhone.dispose();
    editQty.dispose();

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaksi berhasil diperbarui!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> updateTransactionStatus(
    String docId,
    String newStatus,
  ) async {
    try {
      await transactionsRef.doc(docId).update({
        'status': newStatus,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status diperbarui menjadi $newStatus.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui status: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> confirmDeleteTransaction(Map<String, dynamic> item) async {
    final docId = (item['docId'] ?? item['id'] ?? '').toString();
    final customerName = (item['name'] ?? 'pelanggan ini').toString();

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: Text(
          'Transaksi atas nama "$customerName" akan dihapus permanen dari Firestore.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (shouldDelete != true) return;

    try {
      await transactionsRef.doc(docId).delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaksi berhasil dihapus.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus transaksi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    quantityController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Row(
          children: [
            Icon(
              Icons.cleaning_services,
              color: primaryColor,
            ),
            SizedBox(width: 10),
            Text(
              'ShoeClean',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
          ],
        ),
        actions: const [
          Padding(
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
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: transactionsRef
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat data dari Firestore:\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              );
            }

            final bool isLoading =
                snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData;

            final List<Map<String, dynamic>> transactions = snapshot.hasData
                ? snapshot.data!.docs.map((doc) {
                    final data = Map<String, dynamic>.from(doc.data());
                    data['docId'] = doc.id;
                    data['id'] = data['id'] ?? doc.id;
                    return data;
                  }).toList()
                : [];

            final pages = [
              dashboardPage(transactions, isLoading),
              servicesPage(),
              transactionPage(),
              historyPage(transactions, isLoading),
              reportPage(transactions, isLoading),
            ];

            return IndexedStack(
              index: selectedMenu,
              children: pages,
            );
          },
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
  Widget dashboardPage(
    List<Map<String, dynamic>> transactions,
    bool isLoading,
  ) {
    final totalIncome = calculateTotalIncome(transactions);
    final activeOrders = countActiveOrders(transactions);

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
                isLoading ? '...' : formatRupiah(totalIncome),
                Icons.payments,
                Colors.green,
              ),
              statisticCard(
                'Transaksi',
                isLoading ? '...' : '${transactions.length}',
                Icons.receipt_long,
                Colors.blue,
              ),
              statisticCard(
                'Pesanan Aktif',
                isLoading ? '...' : '$activeOrders',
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
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
            key: ValueKey(paymentMethod),
            initialValue: paymentMethod,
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
              if (value != null) {
                setState(() => paymentMethod = value);
              }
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
              onPressed: isSaving ? null : saveTransaction,
              icon: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save),
              label: Text(
                isSaving ? 'Menyimpan...' : 'Simpan Transaksi',
              ),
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
    final DateTime date = parseDate(item['date'] ?? item['createdAt']);
    final int total = (item['total'] as num?)?.toInt() ?? 0;

    final String tanggal = formatDateShort(date);
    final String waktu = '${twoDigits(date.hour)}:${twoDigits(date.minute)}';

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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Divider(),
                receiptRow('No. Transaksi', '${item['id'] ?? '-'}'),
                receiptRow('Tanggal', tanggal),
                receiptRow('Waktu', waktu),
                const Divider(),
                receiptRow('Pelanggan', '${item['name'] ?? '-'}'),
                receiptRow('No. Telepon', '${item['phone'] ?? '-'}'),
                receiptRow('Layanan', '${item['service'] ?? '-'}'),
                receiptRow(
                  'Jumlah Sepatu',
                  '${item['quantity'] ?? 0} pasang',
                ),
                receiptRow('Pembayaran', '${item['payment'] ?? '-'}'),
                const Divider(),
                receiptRow(
                  'Status',
                  '${item['status'] ?? 'Diproses'}',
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
                        formatRupiah(total),
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () => openWhatsAppMessage(
                    item,
                    isCompletedNotice: false,
                  ),
                  icon: const Icon(Icons.chat),
                  label: const Text('Kirim Struk via WhatsApp'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: whatsappColor,
                    foregroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => openWhatsAppMessage(
                    item,
                    isCompletedNotice: true,
                  ),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Notifikasi Sepatu Selesai (WA)'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.green.shade800,
                    side: BorderSide(color: Colors.green.shade600),
                  ),
                ),
                const SizedBox(height: 14),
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
            TextButton.icon(
              onPressed: () => downloadReceiptPdf(item),
              icon: const Icon(Icons.download),
              label: const Text('Download PDF'),
            ),
            ElevatedButton.icon(
              onPressed: () => printReceiptPdf(item),
              icon: const Icon(Icons.print),
              label: const Text('Cetak'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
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
  Widget historyPage(
    List<Map<String, dynamic>> transactions,
    bool isLoading,
  ) {
    final filtered = filterTransactions(transactions);
    const filters = ['Semua', 'Diproses', 'Selesai', 'Diambil'];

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
          const SizedBox(height: 12),
          TextField(
            controller: searchController,
            onChanged: (value) {
              setState(() {
                searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Cari nama, telepon, ID, atau layanan...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchQuery.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        searchController.clear();
                        setState(() {
                          searchQuery = '';
                        });
                      },
                    ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: filters.map((filter) {
                final isSelected = selectedStatusFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: isSelected,
                    selectedColor: primaryColor.withValues(alpha: 0.15),
                    labelStyle: TextStyle(
                      color: isSelected ? primaryColor : Colors.black87,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (_) {
                      setState(() {
                        selectedStatusFilter = filter;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: Text(
                          transactions.isEmpty
                              ? 'Belum ada transaksi.'
                              : 'Transaksi tidak ditemukan.',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final docId =
                              (item['docId'] ?? item['id'] ?? '').toString();
                          final status =
                              (item['status'] ?? 'Diproses').toString();
                          final total = (item['total'] as num?)?.toInt() ?? 0;

                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${item['name'] ?? '-'}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      statusBadge(status),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item['service'] ?? '-'} • '
                                    '${item['quantity'] ?? 0} pasang • '
                                    '${item['payment'] ?? '-'}',
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        formatRupiah(total),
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
                                              if (value == 'Edit') {
                                                showEditTransactionDialog(item);
                                              } else if (value == 'Hapus') {
                                                confirmDeleteTransaction(item);
                                              } else {
                                                updateTransactionStatus(
                                                  docId,
                                                  value,
                                                );
                                              }
                                            },
                                            itemBuilder: (context) => const [
                                              PopupMenuItem(
                                                value: 'Edit',
                                                child: Text('Edit Transaksi'),
                                              ),
                                              PopupMenuDivider(),
                                              PopupMenuItem(
                                                value: 'Diproses',
                                                child: Text('Diproses'),
                                              ),
                                              PopupMenuItem(
                                                value: 'Selesai',
                                                child: Text('Selesai'),
                                              ),
                                              PopupMenuItem(
                                                value: 'Diambil',
                                                child: Text('Diambil'),
                                              ),
                                              PopupMenuDivider(),
                                              PopupMenuItem(
                                                value: 'Hapus',
                                                child: Text(
                                                  'Hapus Transaksi',
                                                  style: TextStyle(
                                                    color: Colors.red,
                                                  ),
                                                ),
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

  // BAR GRAFIK SEDERHANA
  Widget progressBarRow({
    required String label,
    required String trailingText,
    required double ratio,
    required Color color,
  }) {
    final safeRatio = ratio.clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              Text(
                trailingText,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: safeRatio,
              minHeight: 9,
              backgroundColor: color.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  // LAPORAN
  Widget reportPage(
    List<Map<String, dynamic>> transactions,
    bool isLoading,
  ) {
    final periodTx = filterByReportPeriod(transactions);
    final totalIncome = calculateTotalIncome(periodTx);
    final completed = periodTx
        .where(
          (item) =>
              item['status'] == 'Selesai' || item['status'] == 'Diambil',
        )
        .length;
    const periods = ['Semua', 'Hari Ini', '7 Hari', 'Bulan Ini'];
    const paymentMethods = ['Cash', 'Transfer', 'QRIS'];
    const paymentColors = {
      'Cash': Colors.green,
      'Transfer': Colors.blue,
      'QRIS': Colors.purple,
    };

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
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: periods.map((period) {
                final isSelected = selectedReportPeriod == period;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(period),
                    selected: isSelected,
                    selectedColor: primaryColor.withValues(alpha: 0.15),
                    labelStyle: TextStyle(
                      color: isSelected ? primaryColor : Colors.black87,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (_) {
                      setState(() {
                        selectedReportPeriod = period;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: isLoading
                    ? null
                    : () => exportReportPdf(periodTx, printPreview: false),
                icon: const Icon(Icons.download),
                label: const Text('Download Laporan PDF'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
              OutlinedButton.icon(
                onPressed: isLoading
                    ? null
                    : () => exportReportPdf(periodTx, printPreview: true),
                icon: const Icon(Icons.print),
                label: const Text('Cetak Laporan'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          statisticCard(
            'Total Pendapatan ($selectedReportPeriod)',
            isLoading ? '...' : formatRupiah(totalIncome),
            Icons.payments,
            Colors.green,
          ),
          const SizedBox(height: 12),
          statisticCard(
            'Total Transaksi',
            isLoading ? '...' : '${periodTx.length}',
            Icons.receipt,
            Colors.blue,
          ),
          const SizedBox(height: 12),
          statisticCard(
            'Pesanan Selesai / Diambil',
            isLoading ? '...' : '$completed',
            Icons.check_circle,
            Colors.orange,
          ),
          const SizedBox(height: 22),
          const Text(
            'Grafik Pendapatan per Metode Bayar',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: paymentMethods.map((method) {
                final matched = periodTx
                    .where((item) => item['payment'] == method)
                    .toList();
                final income = calculateTotalIncome(matched);
                final ratio = totalIncome == 0 ? 0.0 : income / totalIncome;
                final percent = (ratio * 100).round();

                return progressBarRow(
                  label: '$method (${matched.length}x)',
                  trailingText: '${formatRupiah(income)} ($percent%)',
                  ratio: ratio,
                  color: paymentColors[method] ?? primaryColor,
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Grafik Pendapatan per Layanan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: services.map((service) {
                final matched = periodTx
                    .where((item) => item['service'] == service.name)
                    .toList();
                final income = calculateTotalIncome(matched);
                final ratio = totalIncome == 0 ? 0.0 : income / totalIncome;
                final percent = (ratio * 100).round();

                return progressBarRow(
                  label: '${service.name} (${matched.length} order)',
                  trailingText: '${formatRupiah(income)} ($percent%)',
                  ratio: ratio,
                  color: primaryColor,
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}