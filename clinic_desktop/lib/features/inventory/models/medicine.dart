// lib/features/inventory/models/medicine.dart

class Medicine {
  final int id;
  final String brandName;
  final String genericName;
  final String category;
  final String unitType; // e.g. 'Tablets', 'Bottles', 'Boxes', 'Vials'
  final List<String> symptoms;

  // Computed inventory metrics derived from active batches
  final int totalStock;
  final double activeSellingPrice;
  final String? earliestExpiry;

  const Medicine({
    required this.id,
    required this.brandName,
    required this.genericName,
    required this.category,
    this.unitType = 'Tablets',
    required this.symptoms,
    this.totalStock = 0,
    this.activeSellingPrice = 0.0,
    this.earliestExpiry,
  });
}
