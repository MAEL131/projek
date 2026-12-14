import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  final String id;
  final String name;
  final int price;
  final int stock;
  final String category;
  final String subcategory;
  final String brand;
  final bool featured;
  final String description;

  /// Bisa URL (http...) ATAU gambar dari galeri berformat "data:image/...;base64,..."
  final String imageUrl;
  final String sellerId;

  const Product({
    this.id = '',
    required this.name,
    required this.price,
    this.stock = 0,
    this.category = 'Umum',
    this.subcategory = '',
    this.brand = '',
    this.featured = false,
    this.description = '',
    this.imageUrl = '',
    required this.sellerId,
  });

  bool get soldOut => stock <= 0;

  factory Product.fromMap(String id, Map<String, dynamic> d) {
    return Product(
      id: id,
      name: d['name'] ?? '',
      price: (d['price'] as num?)?.toInt() ?? 0,
      // produk lama yang belum punya field stok dianggap stok 10
      stock: (d['stock'] as num?)?.toInt() ?? 10,
      category: d['category'] ?? 'Umum',
      subcategory: d['subcategory'] ?? '',
      brand: d['brand'] ?? '',
      featured: d['featured'] ?? false,
      description: d['description'] ?? '',
      imageUrl: d['imageUrl'] ?? '',
      sellerId: d['sellerId'] ?? '',
    );
  }

  factory Product.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Product.fromMap(doc.id, doc.data() ?? {});

  Map<String, dynamic> toMap() => {
        'name': name,
        'price': price,
        'stock': stock,
        'category': category,
        'subcategory': subcategory,
        'brand': brand,
        'featured': featured,
        'description': description,
        'imageUrl': imageUrl,
        'sellerId': sellerId,
      };

  Product copyWith({
    String? name,
    int? price,
    int? stock,
    String? category,
    String? subcategory,
    String? brand,
    bool? featured,
    String? description,
    String? imageUrl,
  }) =>
      Product(
        id: id,
        name: name ?? this.name,
        price: price ?? this.price,
        stock: stock ?? this.stock,
        category: category ?? this.category,
        subcategory: subcategory ?? this.subcategory,
        brand: brand ?? this.brand,
        featured: featured ?? this.featured,
        description: description ?? this.description,
        imageUrl: imageUrl ?? this.imageUrl,
        sellerId: sellerId,
      );
}