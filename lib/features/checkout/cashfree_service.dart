import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/api/cftheme/cftheme.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfexceptions.dart';

/// Outcome reported by the Cashfree SDK. The server is always asked for the
/// real status afterwards — this only tells us when the sheet closed.
class CashfreeOutcome {
  final bool sdkSuccess;
  final String? errorMessage;
  final String? errorCode;
  const CashfreeOutcome({required this.sdkSuccess, this.errorMessage, this.errorCode});

  bool get userCancelled {
    final c = (errorCode ?? '').toLowerCase();
    final m = (errorMessage ?? '').toLowerCase();
    return c.contains('cancel') || m.contains('cancel') || c.contains('dropped');
  }
}

/// Thin wrapper around the Cashfree PG SDK (web checkout: UPI, cards,
/// net-banking, wallets, EMI — whatever is enabled on the Cashfree account).
class CashfreeService {
  CashfreeService._();
  static final CashfreeService instance = CashfreeService._();

  final CFPaymentGatewayService _gateway = CFPaymentGatewayService();
  Completer<CashfreeOutcome>? _pending;

  Future<CashfreeOutcome> pay({
    required String orderNo,
    required String paymentSessionId,
    required String environment,
  }) async {
    if (_pending != null && !_pending!.isCompleted) {
      return _pending!.future;
    }
    final completer = Completer<CashfreeOutcome>();
    _pending = completer;

    _gateway.setCallback(
      (String orderId) {
        if (!completer.isCompleted) completer.complete(const CashfreeOutcome(sdkSuccess: true));
      },
      (CFErrorResponse error, String orderId) {
        if (!completer.isCompleted) {
          completer.complete(CashfreeOutcome(
            sdkSuccess: false,
            errorMessage: error.getMessage(),
            errorCode: error.getCode(),
          ));
        }
      },
    );

    try {
      final session = CFSessionBuilder()
          .setEnvironment(environment.toUpperCase() == 'PRODUCTION' ? CFEnvironment.PRODUCTION : CFEnvironment.SANDBOX)
          .setOrderId(orderNo)
          .setPaymentSessionId(paymentSessionId)
          .build();
      final theme = CFThemeBuilder()
          .setNavigationBarBackgroundColorColor('#7C3AED')
          .setNavigationBarTextColor('#FFFFFF')
          .setButtonBackgroundColor('#7C3AED')
          .setButtonTextColor('#FFFFFF')
          .setPrimaryTextColor('#111827')
          .setSecondaryTextColor('#6B7280')
          .build();
      final payment = CFWebCheckoutPaymentBuilder().setSession(session).setTheme(theme).build();
      _gateway.doPayment(payment);
    } on CFException catch (e) {
      debugPrint('Cashfree exception: ${e.message}');
      if (!completer.isCompleted) {
        completer.complete(CashfreeOutcome(sdkSuccess: false, errorMessage: e.message, errorCode: 'sdk_exception'));
      }
    } catch (e) {
      debugPrint('Cashfree error: $e');
      if (!completer.isCompleted) {
        completer.complete(CashfreeOutcome(sdkSuccess: false, errorMessage: '$e', errorCode: 'sdk_error'));
      }
    }
    return completer.future;
  }
}
