class Order {
  final int? id;
  final int? productId;
  final String title;
  final String customerName;
  final String pickupName;
  final String size;
  final String? customerPhone;
  final String? pickupPhone;
  final String deliveryDate;
  final String deliveryTime;
  final String createdAt;
  final double price;
  final String status;
  final String? imagePath;
  final double cost;

  Order({
    this.id,
    this.productId,
    required this.title,
    required this.customerName,
    required this.pickupName,
    required this.size,
    required this.customerPhone,
    required this.pickupPhone,
    required this.deliveryDate,
    required this.deliveryTime,
    required this.createdAt,
    required this.price,
    required this.status,
    this.imagePath,
    this.cost = 0.0,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'productId': productId,
    'title': title,
    'customerName': customerName,
    'pickupName': pickupName,
    'size': size,
    'customerPhone': customerPhone,
    'pickupPhone': pickupPhone,
    'deliveryDate': deliveryDate,
    'deliveryTime': deliveryTime,
    'createdAt': createdAt,
    'price': price,
    'status': status,
    'imagePath': imagePath,
    'cost': cost,
  };

  factory Order.fromMap(Map<String, dynamic> map) {
    String parseDate(dynamic value) {
      if (value == null) return '';
      final s = value.toString();
      if (s.isEmpty) return '';
      return s.split('T').first;
    }

    // Parse cost which can come as number or string
    double parseCost(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0.0;
      return 0.0;
    }

    return Order(
      id: map['id'] as int?,
      productId: map['productId'] as int?,
      title: (map['title'] ?? '') as String,
      customerName: (map['customerName'] ?? '') as String,
      pickupName: (map['pickupName'] ?? '') as String,
      size: (map['size'] ?? '') as String,
      customerPhone: (map['customerPhone'] ?? '') as String,
      pickupPhone: (map['pickupPhone'] ?? '') as String,
      deliveryDate: parseDate(map['deliveryDate']),
      deliveryTime: (map['deliveryTime'] ?? '') as String,
      createdAt: (map['createdAt'] ?? '') as String,
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      status: (map['status'] ?? '') as String,
      imagePath: map['imagePath'] as String?,
      cost: parseCost(map['cost']),
    );
  }
}
