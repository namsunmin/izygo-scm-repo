class Product {
  final String id;
  final String name;
  final String price;
  final int stock;
  final int reorder;
  final String category;
  final String imagePath;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    required this.category,
    required this.imagePath,
    this.reorder = 0,
  });

  // Convert Object -> Map (For Firestore)
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'stock': stock,
      'category': category,
      'imagePath': imagePath,
      'reorder': reorder,
    };
  }

  // Convert Map -> Object (From Firestore)
  factory Product.fromMap(Map<String, dynamic> map, String docId) {
    return Product(
      id: docId,
      name: map['name'] ?? '',
      price: map['price'] ?? 'RM0.00',
      stock: map['stock'] ?? 0,
      category: map['category'] ?? '',
      imagePath: map['imagePath'] ?? '',
      reorder: map['reorder'] ?? 0,
    );
  }
}