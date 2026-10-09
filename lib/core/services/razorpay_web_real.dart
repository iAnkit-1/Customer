// ignore: avoid_web_libraries_in_flutter
import 'dart:js_interop';
// ignore: avoid_web_libraries_in_flutter
import 'dart:js_interop_unsafe';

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
  final options = JSObject();
  options.setProperty('key'.toJS, keyId.toJS);
  options.setProperty('amount'.toJS, amountInPaisa.toJS);
  options.setProperty('currency'.toJS, 'INR'.toJS);
  options.setProperty('name'.toJS, 'Flower Studio'.toJS);
  options.setProperty('description'.toJS, 'Luxurious Blooms Payment Receipt $orderId'.toJS);
  if (razorpayOrderId.isNotEmpty && razorpayOrderId.startsWith('order_') && !razorpayOrderId.contains('sim_')) {
    options.setProperty('order_id'.toJS, razorpayOrderId.toJS);
  }

  final prefill = JSObject();
  prefill.setProperty('contact'.toJS, recipientPhone.toJS);
  prefill.setProperty('name'.toJS, recipientName.toJS);
  options.setProperty('prefill'.toJS, prefill);

  final theme = JSObject();
  theme.setProperty('color'.toJS, '#6E0D25'.toJS);
  options.setProperty('theme'.toJS, theme);

  options.setProperty(
    'handler'.toJS,
    ((JSObject response) {
      final pid = response.getProperty('razorpay_payment_id'.toJS);
      final rpid = response.getProperty('razorpay_order_id'.toJS);
      final sig = response.getProperty('razorpay_signature'.toJS);

      final paymentId = pid != null ? (pid as JSString).toDart : '';
      final rpOrderId = rpid != null ? (rpid as JSString).toDart : razorpayOrderId;
      final signature = sig != null ? (sig as JSString).toDart : '';

      onSuccess(paymentId, rpOrderId, signature);
    }).toJS,
  );

  final modal = JSObject();
  modal.setProperty(
    'ondismiss'.toJS,
    (() {
      onFailure('Payment cancelled by user.');
    }).toJS,
  );
  options.setProperty('modal'.toJS, modal);

  try {
    final rzpConstructor = globalContext.getProperty('Razorpay'.toJS) as JSFunction?;
    if (rzpConstructor != null) {
      final rzpInstance = rzpConstructor.callAsConstructor<JSObject>(options);
      rzpInstance.callMethod('open'.toJS);
    } else {
      onFailure('Razorpay Checkout JS script not loaded.');
    }
  } catch (e) {
    onFailure('Failed to open Razorpay Web Checkout: $e');
  }
}
