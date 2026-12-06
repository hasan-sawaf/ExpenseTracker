import 'package:equatable/equatable.dart';

/// Represents a partial or full USD -> SYP cash exchange recorded on a USD income.
class ConversionEntity extends Equatable {
  const ConversionEntity({
    required this.id,
    required this.usdAmount,
    required this.exchangeRate,
    required this.sypAmount,
    required this.date,
    this.notes = '',
  });

  final String id;
  final double usdAmount;
  final double exchangeRate;
  final int sypAmount;
  final DateTime date;
  final String notes;

  ConversionEntity copyWith({
    String? id,
    double? usdAmount,
    double? exchangeRate,
    int? sypAmount,
    DateTime? date,
    String? notes,
  }) {
    return ConversionEntity(
      id: id ?? this.id,
      usdAmount: usdAmount ?? this.usdAmount,
      exchangeRate: exchangeRate ?? this.exchangeRate,
      sypAmount: sypAmount ?? this.sypAmount,
      date: date ?? this.date,
      notes: notes ?? this.notes,
    );
  }

  @override
  List<Object?> get props => [id, usdAmount, exchangeRate, sypAmount, date, notes];
}
