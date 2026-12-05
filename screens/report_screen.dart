import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../utils/currency_format.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  List<Map<String, dynamic>> sales = [];

  bool isLoading = true;
  int todayRevenue = 0;
  int todayTransactions = 0;
  int todayItems = 0;

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  // Memuat laporan dari SQLite
  Future<void> loadReports() async {
    try {
      final data = await DatabaseHelper.instance.getSales();

      final now = DateTime.now();

      final todaySales = data.where((sale) {
        final date = DateTime.parse(sale['created_at']);

        return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      }).toList();

      int revenue = 0;
      int itemCount = 0;

      for (final sale in todaySales) {
        revenue += sale['total'] as int;

        final items = await DatabaseHelper.instance.getSaleItems(
          sale['id'] as int,
        );

        for (final item in items) {
          itemCount += item['quantity'] as int;
        }
      }

      if (!mounted) return;

      setState(() {
        sales = data;
        todayRevenue = revenue;
        todayTransactions = todaySales.length;
        todayItems = itemCount;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat laporan: $e')));
    }
  }

  // Format tanggal
  String formatDate(String dateString) {
    final date = DateTime.parse(dateString);

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // Format waktu
  String formatTime(String dateString) {
    final date = DateTime.parse(dateString);

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  // Menampilkan detail transaksi
  Future<void> showSaleDetail(Map<String, dynamic> sale) async {
    final items = await DatabaseHelper.instance.getSaleItems(sale['id'] as int);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Detail Transaksi'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Transaksi #${sale['id']}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(formatDate(sale['created_at'])),
                  Text('Jam ${formatTime(sale['created_at'])}'),
                  const Divider(height: 24),

                  const Text(
                    'Barang yang dibeli',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),

                  ...items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['product_name'],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${item['quantity']} x ${formatRupiah(item['price'])}',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            formatRupiah(item['subtotal']),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    );
                  }),

                  const Divider(height: 24),

                  _detailRow('Total', sale['total']),
                  _detailRow('Dibayar', sale['paid_amount']),
                  _detailRow('Kembalian', sale['change_amount']),

                  const SizedBox(height: 8),

                  Text('Metode pembayaran: ${sale['payment_method']}'),
                ],
              ),
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  // Baris informasi transaksi
  Widget _detailRow(String label, int amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          const SizedBox(width: 8),
          Text(
            formatRupiah(amount),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  // Kartu ringkasan laporan
  Widget summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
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

  // Kartu riwayat transaksi
  Widget saleItem(Map<String, dynamic> sale) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F1FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.receipt_long, color: Color(0xFF2563EB)),
        ),
        title: Text(
          'Transaksi #${sale['id']}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${formatDate(sale['created_at'])} • ${formatTime(sale['created_at'])}\n${sale['payment_method']}',
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatRupiah(sale['total']),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF2563EB),
              ),
            ),
            const SizedBox(height: 4),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
        onTap: () => showSaleDetail(sale),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text(
          'Laporan Penjualan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: loadReports,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh laporan',
          ),
        ],
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadReports,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Judul laporan hari ini
                  const Text(
                    'Ringkasan Hari Ini',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatDate(DateTime.now().toIso8601String()),
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),

                  // Omzet
                  summaryCard(
                    title: 'Omzet Hari Ini',
                    value: formatRupiah(todayRevenue),
                    icon: Icons.account_balance_wallet_outlined,
                    color: const Color(0xFF2563EB),
                  ),
                  const SizedBox(height: 12),

                  // Transaksi
                  summaryCard(
                    title: 'Transaksi Hari Ini',
                    value: '$todayTransactions transaksi',
                    icon: Icons.receipt_long,
                    color: Colors.orange,
                  ),
                  const SizedBox(height: 12),

                  // Barang terjual
                  summaryCard(
                    title: 'Barang Terjual Hari Ini',
                    value: '$todayItems barang',
                    icon: Icons.shopping_bag_outlined,
                    color: Colors.green,
                  ),

                  const SizedBox(height: 24),

                  // Riwayat
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Riwayat Transaksi',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${sales.length} transaksi',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Daftar transaksi
                  if (sales.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 55,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Belum ada transaksi',
                            style: TextStyle(color: Colors.grey),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Transaksi yang berhasil akan muncul di sini.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    )
                  else
                    ...sales.map((sale) => saleItem(sale)),
                ],
              ),
            ),
    );
  }
}
