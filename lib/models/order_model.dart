import 'package:cloud_firestore/cloud_firestore.dart';

class OrderItem {
  final String productId;
  final String sellerId;
  final String title;
  final String thumbnail; // URL atau data:image base64
  final int price; // harga satuan (Rupiah)
  final int qty;

  const OrderItem({
    required this.productId,
    required this.title,
    required this.price,
    required this.qty,
    this.sellerId = '',
    this.thumbnail = '',
  });

  int get subtotal => price * qty;

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'sellerId': sellerId,
        'title': title,
        'thumbnail': thumbnail,
        'price': price,
        'qty': qty,
      };

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
        productId: '${m['productId'] ?? ''}',
        sellerId: '${m['sellerId'] ?? ''}',
        title: m['title'] ?? '',
        thumbnail: m['thumbnail'] ?? '',
        price: (m['price'] as num?)?.toInt() ?? 0,
        qty: (m['qty'] as num?)?.toInt() ?? 1,
      );
}

class OrderModel {
  // Status pembayaran
  static const payUnpaid = 'Menunggu Pembayaran';
  static const payPaid = 'Lunas';
  static const payCod = 'Bayar di Tempat';

  final String id;
  final String buyerId;
  final String buyerName;
  final List<String> sellerIds;
  final List<OrderItem> items;
  final int subtotal;
  final int shipping;
  final int total;
  final String status; // Diproses | Dikirim | Selesai | Dibatalkan
  final String recipient;
  final String phone;
  final String address;
  final String note;
  final String paymentMethod;
  final String paymentStatus;
  final String paymentProvider; // mis. BCA, GoPay (terisi setelah bayar)
  final String trackingNumber; // nomor resi (diisi penjual)
  final DateTime createdAt;

  const OrderModel({
    required this.id,
    required this.buyerId,
    required this.items,
    required this.subtotal,
    required this.shipping,
    required this.total,
    required this.status,
    required this.recipient,
    required this.phone,
    required this.address,
    required this.paymentMethod,
    required this.createdAt,
    this.buyerName = '',
    this.sellerIds = const [],
    this.note = '',
    this.paymentStatus = OrderModel.payCod,
    this.paymentProvider = '',
    this.trackingNumber = '',
  });

  int get totalQty => items.fold(0, (s, i) => s + i.qty);

  /// true kalau pesanan masih harus dibayar.
  bool get needsPayment =>
      paymentStatus == payUnpaid && status != 'Dibatalkan';

  /// Item milik satu penjual (pesanan bisa berisi produk beberapa penjual).
  List<OrderItem> itemsFor(String sellerId) =>
      items.where((i) => i.sellerId == sellerId).toList();

  Map<String, dynamic> toMap() => {
        'buyerId': buyerId,
        'buyerName': buyerName,
        'sellerIds': sellerIds,
        'items': items.map((e) => e.toMap()).toList(),
        'subtotal': subtotal,
        'shipping': shipping,
        'total': total,
        'status': status,
        'recipient': recipient,
        'phone': phone,
        'address': address,
        'note': note,
        'paymentMethod': paymentMethod,
        'paymentStatus': paymentStatus,
        'paymentProvider': paymentProvider,
        'trackingNumber': trackingNumber,
        'createdAt': FieldValue.serverTimestamp(),
      };

  factory OrderModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return OrderModel(
      id: doc.id,
      buyerId: d['buyerId'] ?? d['userId'] ?? '',
      buyerName: d['buyerName'] ?? '',
      sellerIds: ((d['sellerIds'] as List?) ?? []).map((e) => '$e').toList(),
      items: ((d['items'] as List?) ?? [])
          .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      subtotal: (d['subtotal'] as num?)?.toInt() ?? 0,
      shipping: (d['shipping'] as num?)?.toInt() ?? 0,
      total: (d['total'] as num?)?.toInt() ?? 0,
      status: d['status'] ?? 'Diproses',
      recipient: d['recipient'] ?? '',
      phone: d['phone'] ?? '',
      address: d['address'] ?? '',
      note: d['note'] ?? '',
      paymentMethod: d['paymentMethod'] ?? '-',
      paymentStatus: d['paymentStatus'] ?? payCod,
      paymentProvider: d['paymentProvider'] ?? '',
      trackingNumber: d['trackingNumber'] ?? '',
      // createdAt bisa null sesaat setelah write (menunggu serverTimestamp)
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}