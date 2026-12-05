class Product {
  final int? id;
  final String name;
  final int price;
  final int stock;
  final String category;

  Product({
    this.id,
    required this.name,
    required this.price,
    required this.stock,
    required this.category,
  });

  // Mengubah objek Product menjadi Map untuk SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'stock': stock,
      'category': category,
    };
  }

  // Mengubah data SQLite menjadi objek Product
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'],
      name: map['name'],
      price: map['price'],
      stock: map['stock'],
      category: map['category'],
    );
  }
}
