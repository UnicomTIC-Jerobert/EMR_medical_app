class MedicineBatch {
  final int id;
  final int medicineId;
  final String batchNumber;
  final int quantityReceived;
  final int quantityRemaining;
  final double costPrice;
  final double sellingPrice;
  final DateTime expiryDate;
  final DateTime receivedDate;

  const MedicineBatch({
    required this.id,
    required this.medicineId,
    required this.batchNumber,
    required this.quantityReceived,
    required this.quantityRemaining,
    required this.costPrice,
    required this.sellingPrice,
    required this.expiryDate,
    required this.receivedDate,
  });

  bool get isExpired => DateTime.now().isAfter(expiryDate);

  bool get isExpiringSoon {
    final diff = expiryDate.difference(DateTime.now()).inDays;
    return diff <= 60 && diff > 0;
  }

  factory MedicineBatch.fromRow(Map<String, dynamic> row) {
    return MedicineBatch(
      id: row['id'] as int,
      medicineId: row['medicine_id'] as int,
      batchNumber: row['batch_number'] as String,
      quantityReceived: row['quantity_received'] as int,
      quantityRemaining: row['quantity_remaining'] as int,
      costPrice: (row['cost_price'] as num).toDouble(),
      sellingPrice: (row['selling_price'] as num).toDouble(),
      expiryDate: DateTime.parse(row['expiry_date'] as String),
      receivedDate: DateTime.parse(row['received_date'] as String),
    );
  }
}
