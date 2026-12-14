// lib/features/billing/models/billing_models.dart

class BillableService {
  final int id;
  final String serviceCode;
  final String name;
  final String category;
  final double standardPrice;
  final String? effectiveFrom;

  BillableService({
    required this.id,
    required this.serviceCode,
    required this.name,
    required this.category,
    required this.standardPrice,
    this.effectiveFrom,
  });

  factory BillableService.fromJson(Map<String, dynamic> json) {
    return BillableService(
      id: json['id'] as int,
      serviceCode: json['service_code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['category'] as String? ?? 'General',
      standardPrice: (json['standard_price'] as num?)?.toDouble() ?? 0.0,
      effectiveFrom: json['effective_from'] as String?,
    );
  }
}

class InvoiceItem {
  final int? serviceId;
  final String serviceName;
  final double unitPrice;
  final int quantity;

  InvoiceItem({
    this.serviceId,
    required this.serviceName,
    required this.unitPrice,
    this.quantity = 1,
  });

  double get total => unitPrice * quantity;

  factory InvoiceItem.fromJson(Map<String, dynamic> json) {
    return InvoiceItem(
      serviceId: json['service_id'] as int?,
      serviceName: json['service_name'] as String? ?? '',
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0.0,
      quantity: json['quantity'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'service_id': serviceId,
        'service_name': serviceName,
        'unit_price': unitPrice,
        'quantity': quantity,
      };
}

class Invoice {
  final String id;
  final int? queueId;
  final String visitId;
  final String patientId;
  final String patientName;
  final double baseConsultationFee;
  final List<InvoiceItem> items;
  final double subtotal;
  final double discountAmount;
  final double grandTotal;
  final String paymentMethod;
  final String createdAt;
  final String invoiceDate;

  Invoice({
    required this.id,
    this.queueId,
    required this.visitId,
    required this.patientId,
    required this.patientName,
    required this.baseConsultationFee,
    required this.items,
    required this.subtotal,
    required this.discountAmount,
    required this.grandTotal,
    required this.paymentMethod,
    required this.createdAt,
    required this.invoiceDate,
  });

  factory Invoice.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? [];
    return Invoice(
      id: json['id'] as String,
      queueId: json['queue_id'] as int?,
      visitId: json['visit_id'] as String? ?? '',
      patientId: json['patient_id'] as String? ?? '',
      patientName: json['patient_name'] as String? ?? '',
      baseConsultationFee:
          (json['base_consultation_fee'] as num?)?.toDouble() ?? 0.0,
      items: rawItems
          .map((e) => InvoiceItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (json['grand_total'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: json['payment_method'] as String? ?? 'Cash',
      createdAt: json['created_at'] as String? ?? '',
      invoiceDate: json['invoice_date'] as String? ?? '',
    );
  }
}

class DailyIncomeSummary {
  final String invoiceDate;
  final int totalInvoices;
  final double totalConsultationRevenue;
  final double totalProceduresRevenue;
  final double totalDiscounts;
  final double totalRevenue;
  final double cashRevenue;
  final double cardRevenue;
  final double onlineRevenue;

  DailyIncomeSummary({
    required this.invoiceDate,
    required this.totalInvoices,
    required this.totalConsultationRevenue,
    required this.totalProceduresRevenue,
    required this.totalDiscounts,
    required this.totalRevenue,
    required this.cashRevenue,
    required this.cardRevenue,
    required this.onlineRevenue,
  });

  factory DailyIncomeSummary.fromJson(Map<String, dynamic> json) {
    return DailyIncomeSummary(
      invoiceDate: json['invoice_date'] as String? ?? '',
      totalInvoices: json['total_invoices'] as int? ?? 0,
      totalConsultationRevenue:
          (json['total_consultation_revenue'] as num?)?.toDouble() ?? 0.0,
      totalProceduresRevenue:
          (json['total_procedures_revenue'] as num?)?.toDouble() ?? 0.0,
      totalDiscounts: (json['total_discounts'] as num?)?.toDouble() ?? 0.0,
      totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0.0,
      cashRevenue: (json['cash_revenue'] as num?)?.toDouble() ?? 0.0,
      cardRevenue: (json['card_revenue'] as num?)?.toDouble() ?? 0.0,
      onlineRevenue: (json['online_revenue'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
