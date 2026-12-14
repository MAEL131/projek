class Address {
  final String id;
  final String label; // mis. Rumah, Kantor
  final String recipient;
  final String phone;
  final String address;
  final bool isDefault;

  const Address({
    this.id = '',
    required this.label,
    required this.recipient,
    required this.phone,
    required this.address,
    this.isDefault = false,
  });

  Map<String, dynamic> toMap() => {
        'label': label,
        'recipient': recipient,
        'phone': phone,
        'address': address,
        'isDefault': isDefault,
      };

  factory Address.fromMap(String id, Map<String, dynamic> d) => Address(
        id: id,
        label: d['label'] ?? '',
        recipient: d['recipient'] ?? '',
        phone: d['phone'] ?? '',
        address: d['address'] ?? '',
        isDefault: d['isDefault'] ?? false,
      );
}