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
    // SIMULATED CR-04: Safely handle unexpected data types
    final nameValue = map['name'];
    final stockValue = map['stock'];
    final reorderValue = map['reorder'];
    final categoryValue = map['category'];
    final imagePathValue = map['imagePath'];

    return Product(
      id: docId,
      name: nameValue is String ? nameValue : '',
      price: map['price'] ?? 'RM0.00',
      stock: stockValue is int ? stockValue : 0,
      category: categoryValue is String ? categoryValue : '',
      imagePath: imagePathValue is String ? imagePathValue : '',
      reorder: reorderValue is int ? reorderValue : 0,
    );
  }
}