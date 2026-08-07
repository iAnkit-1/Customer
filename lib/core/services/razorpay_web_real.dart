// ignore: avoid_web_libraries_in_flutter
import 'dart:js';

void openRazorpayWebCheckout({
  required String keyId,
  required int amountInPaisa,
  required String razorpayOrderId,
  required String orderId,
  required String recipientName,
  required String recipientPhone,
  required Function(String paymentId, String rpOrderId, String signature) onSuccess,
  required Function(String error) onFailure,
}) {
  final options = {
    'key': keyId,
    'amount': amountInPaisa,
    'currency': 'INR',
    'name': 'Flower Studio',
    'description': 'Luxurious Blooms Payment Receipt $orderId',
    'order_id': razorpayOrderId,
    'prefill': {
      'contact': recipientPhone,
      'name': recipientName,
    },
    'theme': {
      'color': '#6E0D25',
    },
    'handler': allowInterop((response) {
      final paymentId = (response['razorpay_payment_id'] ?? '').toString();
      final rpOrderId = (response['razorpay_order_id'] ?? razorpayOrderId).toString();
      final signature = (response['razorpay_signature'] ?? '').toString();
      onSuccess(paymentId, rpOrderId, signature);
    }),
    'modal': {
      'ondismiss': allowInterop(() {
        onFailure('Payment cancelled by user.');
      }),
    }
  };

  try {
    final rzpClass = context['Razorpay'];
    if (rzpClass != null) {
      final rzpInstance = JsObject(rzpClass, [JsObject.jsify(options)]);
      rzpInstance.callMethod('open', []);
    } else {
      onFailure('Razorpay Checkout JS script not loaded.');
    }
  } catch (e) {
    onFailure('Failed to open Razorpay Web Checkout: $e');
  }
}
