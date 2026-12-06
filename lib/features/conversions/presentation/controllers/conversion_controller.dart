import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/error/exceptions.dart';
import 'package:expense_tracker/core/utils/currency_calculator.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:get/get.dart';

/// GetX ViewModel for the Convert USD Income -> SYP sheet/modal.
///
/// Leaves [exchangeRate] unset initially so the user explicitly enters the
/// actual USD <-> SYP exchange rate used (or taps [useAppDailyRate]).
class ConversionController extends GetxController {
  ConversionController({
    required TransactionEntity initialIncome,
    required this.appDailyRate,
    required this.addIncomeConversion,
    required this.deleteIncomeConversion,
  })  : income = initialIncome.obs,
        usdAmount = initialIncome.remainingUSD.obs;

  final double appDailyRate;
  final AddIncomeConversionUseCase addIncomeConversion;
  final DeleteIncomeConversionUseCase deleteIncomeConversion;

  final Rx<TransactionEntity> income;
  final RxDouble usdAmount;
  final RxDouble exchangeRate = 0.0.obs;
  final Rx<DateTime> date = DateTime.now().toUtc().obs;
  final RxString notes = ''.obs;
  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();
  final RxInt fieldSyncNonce = 0.obs;

  bool get isFullyExchanged =>
      income.value.remainingUSD <= AppConstants.conversionTolerance;

  int? get receiveSypPreview {
    if (usdAmount.value <= 0 || exchangeRate.value <= 0) return null;
    return CurrencyCalculator.calculateConvertedSyp(
      usdAmount: usdAmount.value,
      exchangeRate: exchangeRate.value,
    );
  }

  void setPercentOfRemaining(double ratio) {
    final rem = income.value.remainingUSD;
    if (rem <= 0) return;
    usdAmount.value = CurrencyCalculator.round2(rem * ratio);
    errorMessage.value = null;
    fieldSyncNonce.value++;
  }

  void useAppDailyRate() {
    exchangeRate.value = appDailyRate;
    errorMessage.value = null;
    fieldSyncNonce.value++;
  }

  Future<bool> recordConversion() async {
    if (isFullyExchanged) {
      errorMessage.value =
          'All of this amount has already been exchanged to SYP.';
      return false;
    }
    isSubmitting.value = true;
    errorMessage.value = null;
    try {
      final conversion = ConversionEntity(
        id: '',
        usdAmount: usdAmount.value,
        exchangeRate: exchangeRate.value,
        sypAmount: CurrencyCalculator.calculateConvertedSyp(
          usdAmount: usdAmount.value,
          exchangeRate: exchangeRate.value,
        ),
        date: date.value,
        notes: notes.value,
      );

      final updated = await addIncomeConversion(
        income: income.value,
        conversion: conversion,
      );

      income.value = updated;
      usdAmount.value = updated.remainingUSD;
      exchangeRate.value = 0;
      notes.value = '';
      fieldSyncNonce.value++;
      return true;
    } on AppException catch (e) {
      errorMessage.value = e.message;
      return false;
    } catch (_) {
      errorMessage.value = 'Something went wrong. Please try again.';
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> removeConversion(String conversionId) async {
    isSubmitting.value = true;
    errorMessage.value = null;
    try {
      final updated = await deleteIncomeConversion(
        transactionId: income.value.id,
        conversionId: conversionId,
      );
      income.value = updated;
      usdAmount.value = updated.remainingUSD;
      fieldSyncNonce.value++;
      return true;
    } on AppException catch (e) {
      errorMessage.value = e.message;
      return false;
    } catch (_) {
      errorMessage.value = 'Something went wrong. Please try again.';
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }
}
