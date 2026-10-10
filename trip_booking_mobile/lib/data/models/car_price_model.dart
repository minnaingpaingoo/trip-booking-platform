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

  factory CarPriceModel.fromJson(Map<String, dynamic> json) {
    return CarPriceModel(
      id: json['id'] as int,
      packageId: json['package_id'] as int,
      car1Price: (json['car1_price'] as num?)?.toInt() ?? 0,
      car2Price: (json['car2_price'] as num?)?.toInt() ?? 0,
      car3Price: (json['car3_price'] as num?)?.toInt() ?? 0,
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
