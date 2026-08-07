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
  // Stub for native mobile platform (mobile platform uses razorpay_flutter plugin)
}
