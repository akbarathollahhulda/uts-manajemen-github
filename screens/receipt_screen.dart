import 'package:material_ui/material_ui.dart';

import '../utils/currency_format.dart';

class ReceiptScreen extends StatelessWidget {
  final Map<String, dynamic> sale;
  final List<Map<String, dynamic>> items;

  const ReceiptScreen({super.key, required this.sale, required this.items});

  int toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value.toString()) ?? 0;
  }

  String formatDate(String value) {
    final date = DateTime.tryParse(value);

    if (date == null) return value;

    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String formatTime(String value) {
    final date = DateTime.tryParse(value);

    if (date == null) return '-';

    return '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  Widget receiptRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = toInt(sale['total']);
    final paid = toInt(sale['paid_amount']);
    final change = toInt(sale['change_amount']);
    final date = sale['created_at']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Struk Transaksi')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.store, size: 45),

                    const SizedBox(height: 10),

                    const Text(
                      'WARUNG BU SRI',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const Text('Struk Pembelian', textAlign: TextAlign.center),

                    const SizedBox(height: 20),

                    const Divider(),

                    receiptRow('No. Transaksi', '#${sale['id'] ?? '-'}'),

                    receiptRow('Tanggal', formatDate(date)),

                    receiptRow('Waktu', formatTime(date)),

                    const Divider(),

                    const Text(
                      'DETAIL PEMBELIAN',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 12),

                    ...items.map((item) {
                      final name = item['product_name']?.toString() ?? 'Produk';

                      final price = toInt(item['price']);
                      final quantity = toInt(item['quantity']);
                      final subtotal = toInt(item['subtotal']);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            const SizedBox(height: 4),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('$quantity x ${formatRupiah(price)}'),
                                Text(formatRupiah(subtotal)),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),

                    const Divider(),

                    receiptRow('TOTAL', formatRupiah(total), bold: true),

                    receiptRow(
                      'Metode Pembayaran',
                      (sale['payment_method'] ?? '-').toString().toUpperCase(),
                    ),

                    receiptRow('Uang Dibayar', formatRupiah(paid)),

                    receiptRow('Kembalian', formatRupiah(change), bold: true),

                    const Divider(),

                    const SizedBox(height: 12),

                    const Text(
                      'Terima kasih telah berbelanja!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),

                    const Text(
                      'Semoga Anda puas dengan pelayanan kami.',
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      '--- Selamat Berbelanja Kembali ---',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
