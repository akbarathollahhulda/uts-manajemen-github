import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/product.dart';
import '../utils/currency_format.dart';
import 'receipt_screen.dart';

class CashierScreen extends StatefulWidget {
  const CashierScreen({super.key});

  @override
  State<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends State<CashierScreen> {
  List<Product> products = [];
  final Map<int, int> cart = {};

  final TextEditingController searchController = TextEditingController();
  final TextEditingController paymentController = TextEditingController();

  String paymentMethod = 'Tunai';
  bool isLoading = true;
  bool isProcessing = false;

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  @override
  void dispose() {
    searchController.dispose();
    paymentController.dispose();
    super.dispose();
  }

  // =========================================================
  // MEMUAT PRODUK
  // =========================================================

  Future<void> loadProducts() async {
    try {
      final data = await DatabaseHelper.instance.getProducts();

      if (!mounted) return;

      setState(() {
        products = data.map((item) => Product.fromMap(item)).toList();
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat produk: $e')));
    }
  }

  // =========================================================
  // KERANJANG BELANJA
  // =========================================================

  void addToCart(Product product) {
    if (product.id == null) return;

    if (product.stock <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${product.name} stoknya habis')));
      return;
    }

    final quantity = cart[product.id] ?? 0;

    if (quantity >= product.stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stok ${product.name} tidak mencukupi')),
      );
      return;
    }

    setState(() {
      cart[product.id!] = quantity + 1;
    });
  }

  void decreaseQuantity(Product product) {
    if (product.id == null) return;

    final quantity = cart[product.id] ?? 0;

    setState(() {
      if (quantity <= 1) {
        cart.remove(product.id);
      } else {
        cart[product.id!] = quantity - 1;
      }
    });
  }

  void increaseQuantity(Product product) {
    addToCart(product);
  }

  void clearCart() {
    setState(() {
      cart.clear();
      paymentController.clear();
    });
  }

  // =========================================================
  // PERHITUNGAN TRANSAKSI
  // =========================================================

  int get total {
    int result = 0;

    for (final product in products) {
      final quantity = cart[product.id] ?? 0;
      result += product.price * quantity;
    }

    return result;
  }

  int get totalItems {
    return cart.values.fold(0, (sum, quantity) => sum + quantity);
  }

  int get paidAmount {
    if (paymentMethod == 'QRIS') {
      return total;
    }

    final input = paymentController.text
        .replaceAll('.', '')
        .replaceAll(',', '')
        .replaceAll('Rp', '')
        .trim();

    return int.tryParse(input) ?? 0;
  }

  int get changeAmount {
    final result = paidAmount - total;
    return result < 0 ? 0 : result;
  }

  List<Product> get cartProducts {
    return products.where((product) {
      return cart.containsKey(product.id);
    }).toList();
  }

  // =========================================================
  // CHECKOUT DAN BUKA STRUK
  // =========================================================

  Future<void> checkout() async {
    if (isProcessing) return;

    if (cart.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Keranjang masih kosong')));
      return;
    }

    if (paymentMethod == 'Tunai' && paidAmount < total) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Uang pembayaran masih kurang')),
      );
      return;
    }

    final completedTotal = total;
    final completedPaid = paidAmount;
    final completedMethod = paymentMethod;

    setState(() {
      isProcessing = true;
    });

    try {
      final items = cartProducts.map((product) {
        return {
          'product_id': product.id,
          'product_name': product.name,
          'price': product.price,
          'quantity': cart[product.id] ?? 0,
        };
      }).toList();

      // Simpan transaksi dan kurangi stok melalui database.
      await DatabaseHelper.instance.createSale(
        items: items,
        total: completedTotal,
        paymentMethod: completedMethod,
        paidAmount: completedPaid,
      );

      // Ambil transaksi terakhir yang tersimpan.
      final sales = await DatabaseHelper.instance.getSales();

      if (sales.isEmpty) {
        throw Exception('Data transaksi tidak ditemukan');
      }

      final completedSale = sales.first;
      final saleId = int.parse(completedSale['id'].toString());

      // Ambil detail barang dari transaksi.
      final saleItems = await DatabaseHelper.instance.getSaleItems(saleId);

      if (!mounted) return;

      // Kosongkan keranjang setelah transaksi berhasil.
      setState(() {
        cart.clear();
        paymentController.clear();
        paymentMethod = 'Tunai';
        isProcessing = false;
      });

      // Perbarui stok produk.
      await loadProducts();

      if (!mounted) return;

      // Buka halaman struk.
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              ReceiptScreen(sale: completedSale, items: saleItems),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isProcessing = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Transaksi gagal: $e')));
    }
  }

  // =========================================================
  // KARTU PRODUK
  // =========================================================

  Widget productItem(Product product) {
    final quantity = cart[product.id] ?? 0;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F1FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.inventory_2_outlined,
            color: Color(0xFF2563EB),
          ),
        ),
        title: Text(
          product.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(formatRupiah(product.price)),
              Text(
                'Stok: ${product.stock}',
                style: TextStyle(
                  color: product.stock <= 5 ? Colors.red : Colors.grey,
                ),
              ),
            ],
          ),
        ),
        trailing: product.stock <= 0
            ? const Text('Habis', style: TextStyle(color: Colors.red))
            : ElevatedButton(
                onPressed: () => addToCart(product),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                ),
                child: Text(quantity > 0 ? '+ $quantity' : '+'),
              ),
      ),
    );
  }

  // =========================================================
  // ITEM KERANJANG
  // =========================================================

  Widget cartItem(Product product) {
    final quantity = cart[product.id] ?? 0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  formatRupiah(product.price * quantity),
                  style: const TextStyle(
                    color: Color(0xFF2563EB),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => decreaseQuantity(product),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text(
            '$quantity',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          IconButton(
            onPressed: () => increaseQuantity(product),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // TAMPILAN UTAMA
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final filteredProducts = products.where((product) {
      return product.name.toLowerCase().contains(
        searchController.text.toLowerCase(),
      );
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text(
          'Kasir Warung Bu Sri',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  // PENCARIAN PRODUK
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextField(
                      controller: searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Cari produk...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),

                  // DAFTAR PRODUK
                  Expanded(
                    child: filteredProducts.isEmpty
                        ? const Center(child: Text('Produk tidak ditemukan'))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: filteredProducts.length,
                            itemBuilder: (context, index) {
                              return productItem(filteredProducts[index]);
                            },
                          ),
                  ),

                  // PANEL KERANJANG
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(22),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // JUDUL KERANJANG
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Keranjang Belanja',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            Text('$totalItems barang'),
                          ],
                        ),

                        const SizedBox(height: 8),

                        // DAFTAR BARANG
                        if (cart.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'Belum ada produk yang dipilih',
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        else
                          SizedBox(
                            height: 120,
                            child: ListView.builder(
                              itemCount: cartProducts.length,
                              itemBuilder: (context, index) {
                                return cartItem(cartProducts[index]);
                              },
                            ),
                          ),

                        const Divider(),

                        // TOTAL BELANJA
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total Belanja',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              formatRupiah(total),
                              style: const TextStyle(
                                color: Color(0xFF2563EB),
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // METODE PEMBAYARAN
                        DropdownButtonFormField<String>(
                          initialValue: paymentMethod,
                          decoration: InputDecoration(
                            labelText: 'Metode Pembayaran',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Tunai',
                              child: Text('Tunai'),
                            ),
                            DropdownMenuItem(
                              value: 'QRIS',
                              child: Text('QRIS'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value == null) return;

                            setState(() {
                              paymentMethod = value;
                              paymentController.clear();
                            });
                          },
                        ),

                        // INPUT PEMBAYARAN TUNAI
                        if (paymentMethod == 'Tunai') ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: paymentController,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Uang Pembayaran',
                              hintText: 'Masukkan nominal uang',
                              prefixText: 'Rp ',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 12),

                        // KEMBALIAN
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Kembalian'),
                            Text(
                              formatRupiah(changeAmount),
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // TOMBOL CHECKOUT
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: isProcessing ? null : checkout,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: isProcessing
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : const Text(
                                    'Checkout / Bayar',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
