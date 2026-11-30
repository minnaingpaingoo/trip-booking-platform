class CarPriceModel {
  final int id;
  final int packageId;
  final int car1Price; // Probox (Max: 4 Tourists)
  final int car2Price; // Combi (Max: 8 Tourists)
  final int car3Price; // Express (Max: 25 Tourists)

  CarPriceModel({
    required this.id,
    required this.packageId,
    required this.car1Price,
    required this.car2Price,
    required this.car3Price,
  });

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  factory CarPriceModel.fromJson(
    Map<String, dynamic> json, {
    String? docId,
  }) {
    final parsedId = _parseInt(json['id']);
    return CarPriceModel(
      id: parsedId != 0 ? parsedId : _parseInt(docId),
      packageId: _parseInt(json['package_id'] ?? json['packageId']),
      car1Price: _parseInt(json['car1_price'] ?? json['car1Price']),
      car2Price: _parseInt(json['car2_price'] ?? json['car2Price']),
      car3Price: _parseInt(json['car3_price'] ?? json['car3Price']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'package_id': packageId,
      'car1_price': car1Price,
      'car2_price': car2Price,
      'car3_price': car3Price,
    };
  }
}
