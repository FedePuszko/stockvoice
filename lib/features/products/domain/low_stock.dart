import '../../../core/database/app_database.dart';

/// Un producto está "por reponer" si tiene stock mínimo definido y su stock
/// llegó a ese mínimo o bajó de él.
bool isLowStock(Product product) {
  final min = product.minStock;
  return min != null && product.stock <= min;
}