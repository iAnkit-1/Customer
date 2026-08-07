import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class RazorpaySimulatorSheet extends StatefulWidget {
  final double amount;
  final String razorpayOrderId;
  final Function(String paymentId, String signature, String chosenMethod) onSuccess;
  final Function(String error) onFailure;

  const RazorpaySimulatorSheet({
    super.key,
    required this.amount,
    required this.razorpayOrderId,
    required this.onSuccess,
    required this.onFailure,
  });

  @override
  State<RazorpaySimulatorSheet> createState() => _RazorpaySimulatorSheetState();
}

enum SimulatorView { methodsMenu, cardInput, upiSelector, upiQr, connecting, bankAuth, processing, success, failed }

class _RazorpaySimulatorSheetState extends State<RazorpaySimulatorSheet> {
  SimulatorView _currentView = SimulatorView.methodsMenu;
  String _statusText = '';
  String _finalChosenMethod = 'card';
  
  // UPI inputs
  final TextEditingController _upiIdController = TextEditingController(text: 'success@razorpay');
  int _upiCountdown = 60;
  Timer? _upiTimer;

  // Card inputs
  final TextEditingController _cardNumberController = TextEditingController();
  final TextEditingController _cardHolderController = TextEditingController();
  final TextEditingController _cardExpiryController = TextEditingController();
  final TextEditingController _cardCvvController = TextEditingController();
  
  // Bank OTP input
  final TextEditingController _otpController = TextEditingController(text: '123456');

  // COD configurations
  final double _codFee = 49.0;

  @override
  void initState() {
    super.initState();
    _cardNumberController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _upiTimer?.cancel();
    _upiIdController.dispose();
    _cardNumberController.dispose();
    _cardHolderController.dispose();
    _cardExpiryController.dispose();
    _cardCvvController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _backToMenu() {
    _upiTimer?.cancel();
    setState(() {
      _currentView = SimulatorView.methodsMenu;
    });
  }

  void _startUpiCountdown() {
    _upiCountdown = 60;
    _upiTimer?.cancel();
    _upiTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_upiCountdown > 0) {
        setState(() {
          _upiCountdown--;
        });
      } else {
        timer.cancel();
        _triggerFailure('UPI payment request timed out.');
      }
    });
  }

  void _processPayment(String method) {
    _finalChosenMethod = method;
    _upiTimer?.cancel();
    setState(() {
      _currentView = SimulatorView.processing;
      _statusText = 'Verifying credentials and completing transaction...';
    });

    Future.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      setState(() {
        _currentView = SimulatorView.success;
        _statusText = method == 'cod' ? 'Order Placed successfully!' : 'Payment Successful!';
      });

      Future.delayed(const Duration(milliseconds: 1500), () {
        if (!mounted) return;
        Navigator.of(context).pop();
        final mockPaymentId = method == 'cod' ? 'pay_cod_sim' : 'pay_${_randomString(9)}';
        final mockSignature = 'simulated_signature_ok';
        widget.onSuccess(mockPaymentId, mockSignature, method);
      });
    });
  }

  void _triggerFailure(String message) {
    _upiTimer?.cancel();
    setState(() {
      _currentView = SimulatorView.failed;
      _statusText = message;
    });

    Future.delayed(const Duration(milliseconds: 2000), () {
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onFailure(message);
    });
  }

  void _submitCardDetails() {
    if (_cardNumberController.text.replaceAll(' ', '').length < 16) {
      _showLocalError('Please enter a valid 16-digit card number.');
      return;
    }
    if (_cardExpiryController.text.length < 5) {
      _showLocalError('Please enter card expiry (MM/YY).');
      return;
    }
    if (_cardCvvController.text.length < 3) {
      _showLocalError('Please enter a valid 3-digit CVV.');
      return;
    }
    if (_cardHolderController.text.trim().isEmpty) {
      _showLocalError('Please enter cardholder name.');
      return;
    }

    setState(() {
      _currentView = SimulatorView.connecting;
      _statusText = 'Securing connection to Bank Secure Server...';
    });

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      setState(() {
        _currentView = SimulatorView.bankAuth;
        _statusText = 'Simulating Bank 3D-Secure authentication...';
      });
    });
  }

  void _submitUpiId() {
    final upi = _upiIdController.text.trim();
    if (upi.isEmpty || !upi.contains('@')) {
      _showLocalError('Please enter a valid UPI ID (e.g. name@upi).');
      return;
    }

    setState(() {
      _currentView = SimulatorView.bankAuth;
      _finalChosenMethod = 'upi';
      _statusText = 'Awaiting authorization in your UPI app...';
      _startUpiCountdown();
    });
  }

  void _showLocalError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
    );
  }

  String _randomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(length, (index) => chars[(DateTime.now().microsecondsSinceEpoch + index) % chars.length]).join();
  }

  String _getCardType() {
    final num = _cardNumberController.text.replaceAll(' ', '');
    if (num.startsWith('4')) return 'Visa';
    if (num.startsWith('5')) return 'Mastercard';
    if (num.startsWith('3')) return 'Amex';
    return 'Card';
  }

  @override
  Widget build(BuildContext context) {
    final double grandTotal = _currentView == SimulatorView.methodsMenu || _currentView == SimulatorView.connecting
        ? widget.amount
        : (_finalChosenMethod == 'cod' ? (widget.amount + _codFee) : widget.amount);

    return Container(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF0C132E), // Razorpay Dark Blue Theme
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Razorpay Style Brand Header
            Row(
              children: [
                if (_currentView == SimulatorView.cardInput ||
                    _currentView == SimulatorView.upiSelector ||
                    _currentView == SimulatorView.upiQr)
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 18),
                    onPressed: _backToMenu,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E5BFF),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'R',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Flower Studio',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Secured by Razorpay Checkout',
                        style: TextStyle(
                          color: Colors.white30,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${grandTotal.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'INR',
                      style: TextStyle(
                        color: Colors.white30,
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(color: Colors.white10, height: 32),

            // Content Panel
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _buildViewContent(grandTotal),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildViewContent(double currentTotal) {
    switch (_currentView) {
      case SimulatorView.methodsMenu:
        return Column(
          key: const ValueKey(SimulatorView.methodsMenu),
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Select Payment Method',
                  style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
              ),
            ),
            
            // Cards option
            _buildOptionTile(
              icon: Icons.credit_card,
              title: 'Card (Visa, Mastercard, RuPay, Amex)',
              subtitle: 'Pay using Credit or Debit Cards',
              onTap: () {
                setState(() {
                  _currentView = SimulatorView.cardInput;
                  _finalChosenMethod = 'card';
                });
              },
            ),
            const SizedBox(height: 12),

            // UPI Options
            _buildOptionTile(
              icon: Icons.mobile_screen_share,
              title: 'UPI (GPay / PhonePe / Paytm / ID)',
              subtitle: 'Instant authorization using UPI Apps',
              onTap: () {
                setState(() {
                  _currentView = SimulatorView.upiSelector;
                  _finalChosenMethod = 'upi';
                });
              },
            ),
            const SizedBox(height: 12),

            // Cash on Delivery (COD)
            _buildOptionTile(
              icon: Icons.payments,
              title: 'Cash on Delivery (COD)',
              subtitle: 'Pay on delivery with Cash/UPI',
              onTap: () {
                _processPayment('cod');
              },
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => _triggerFailure('Payment cancelled by customer.'),
              child: const Text('Cancel & Return to Cart', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
            ),
          ],
        );

      case SimulatorView.cardInput:
        return Column(
          key: const ValueKey(SimulatorView.cardInput),
          children: [
            // Card mockup
            Container(
              height: 140,
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2E0854), Color(0xFF6E0D25)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Icon(Icons.contactless, color: Colors.white, size: 20),
                      Text(
                        _getCardType(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                  Text(
                    _cardNumberController.text.isEmpty ? '•••• •••• •••• ••••' : _cardNumberController.text,
                    style: const TextStyle(color: Colors.white, fontSize: 16, letterSpacing: 2, fontWeight: FontWeight.bold),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('CARDHOLDER', style: TextStyle(color: Colors.white54, fontSize: 7)),
                          Text(
                            _cardHolderController.text.isEmpty ? 'YOUR NAME' : _cardHolderController.text.toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('EXPIRES', style: TextStyle(color: Colors.white54, fontSize: 7)),
                          Text(
                            _cardExpiryController.text.isEmpty ? 'MM/YY' : _cardExpiryController.text,
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Inputs
            TextFormField(
              controller: _cardNumberController,
              keyboardType: TextInputType.number,
              maxLength: 19,
              style: const TextStyle(color: Colors.white),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                _CardNumberInputFormatter(),
              ],
              decoration: const InputDecoration(
                hintText: 'Card Number',
                fillColor: Colors.white10,
                filled: true,
                prefixIcon: Icon(Icons.credit_card, color: Colors.white70),
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _cardExpiryController,
                    keyboardType: TextInputType.number,
                    maxLength: 5,
                    style: const TextStyle(color: Colors.white),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      _CardExpiryInputFormatter(),
                    ],
                    decoration: const InputDecoration(
                      hintText: 'Expiry (MM/YY)',
                      fillColor: Colors.white10,
                      filled: true,
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _cardCvvController,
                    keyboardType: TextInputType.number,
                    maxLength: 3,
                    obscureText: true,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: 'CVV',
                      fillColor: Colors.white10,
                      filled: true,
                      counterText: '',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cardHolderController,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Cardholder Name',
                fillColor: Colors.white10,
                filled: true,
                prefixIcon: Icon(Icons.person, color: Colors.white70),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitCardDetails,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E5BFF)),
                child: Text('PAY ₹${currentTotal.toStringAsFixed(0)}'),
              ),
            ),
          ],
        );

      case SimulatorView.upiSelector:
        return Column(
          key: const ValueKey(SimulatorView.upiSelector),
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() => _currentView = SimulatorView.upiQr);
                      _startUpiCountdown();
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF0E5BFF)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('Show QR Code', style: TextStyle(color: Color(0xFF0E5BFF), fontSize: 12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'OR ENTER UPI ID',
              style: TextStyle(color: Colors.white30, fontSize: 10, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _upiIdController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Enter UPI ID (e.g. mobile@upi)',
                fillColor: Colors.white10,
                filled: true,
                prefixIcon: Icon(Icons.alternate_email, color: Colors.white70),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitUpiId,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E5BFF)),
                child: Text('PAY ₹${currentTotal.toStringAsFixed(0)} VIA UPI'),
              ),
            ),
          ],
        );

      case SimulatorView.upiQr:
        return Column(
          key: const ValueKey(SimulatorView.upiQr),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Icon(Icons.qr_code_scanner, size: 150, color: Color(0xFF0C132E)),
                  const SizedBox(height: 8),
                  const Text(
                    'Scan with BHIM, GPay, PhonePe, or Paytm',
                    style: TextStyle(color: Colors.black54, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Expires in: ${(_upiCountdown ~/ 60)}:${(_upiCountdown % 60).toString().padLeft(2, '0')}',
                    style: const TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _processPayment('upi'),
              icon: const Icon(Icons.check_circle, color: Colors.white, size: 18),
              label: const Text('SIMULATE SCAN SUCCESS'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0E5BFF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        );

      case SimulatorView.connecting:
      case SimulatorView.processing:
        return Column(
          key: ValueKey(_currentView),
          children: [
            const SizedBox(height: 24),
            const SizedBox(
              width: 50,
              height: 50,
              child: CircularProgressIndicator(
                strokeWidth: 4,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF0E5BFF)),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _statusText,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 24),
          ],
        );

      case SimulatorView.bankAuth:
        if (_finalChosenMethod == 'upi') {
          return Column(
            key: const ValueKey(SimulatorView.bankAuth),
            children: [
              const SizedBox(height: 12),
              const Icon(Icons.phonelink_ring, size: 54, color: Color(0xFF0E5BFF)),
              const SizedBox(height: 16),
              Text(
                'Approval Request Sent to UPI ID:\n"${_upiIdController.text.trim()}"',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                'Open your UPI app to approve payment of ₹${currentTotal.toStringAsFixed(0)} within ${(_upiCountdown ~/ 60).toString().padLeft(2, '0')}:${(_upiCountdown % 60).toString().padLeft(2, '0')}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54, fontSize: 11),
              ),
              const SizedBox(height: 20),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.notifications_active, color: Colors.amber, size: 20),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Simulated UPI Request', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                          Text('Tap Approve to authorize payment.', style: TextStyle(color: Colors.white70, fontSize: 9)),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => _processPayment('upi'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0E5BFF),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('APPROVE', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          );
        } else {
          // Card OTP simulation
          return Column(
            key: const ValueKey(SimulatorView.bankAuth),
            children: [
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.security, color: Colors.green, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'SafeBank Simulated 3D-Secure',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white10, height: 24),
                    const Text(
                      'Enter the OTP sent to your registered mobile to authorize transaction.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: 160,
                      child: TextField(
                        controller: _otpController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        obscureText: true,
                        maxLength: 6,
                        style: const TextStyle(color: Colors.white, fontSize: 20, letterSpacing: 8, fontWeight: FontWeight.bold),
                        decoration: const InputDecoration(
                          counterText: '',
                          fillColor: Colors.white10,
                          filled: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton(
                          onPressed: () => _triggerFailure('OTP auth failed.'),
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white24)),
                          child: const Text('CANCEL', style: TextStyle(color: Colors.white60, fontSize: 12)),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          onPressed: () => _processPayment('card'),
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0E5BFF)),
                          child: const Text('SUBMIT OTP', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        }

      case SimulatorView.success:
        return const Column(
          key: ValueKey(SimulatorView.success),
          children: [
            SizedBox(height: 24),
            Icon(Icons.check_circle, color: Colors.green, size: 72),
            SizedBox(height: 20),
            Text(
              'Order Processed!',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Redirecting you to Flower Studio...',
              style: TextStyle(color: Colors.white54, fontSize: 11),
            ),
            SizedBox(height: 24),
          ],
        );

      case SimulatorView.failed:
        return Column(
          key: const ValueKey(SimulatorView.failed),
          children: [
            const SizedBox(height: 24),
            const Icon(Icons.error_outline, color: Colors.red, size: 72),
            const SizedBox(height: 20),
            const Text(
              'Transaction Failed',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _statusText,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
            const SizedBox(height: 24),
          ],
        );
    }
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF0E5BFF), size: 24),
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.white30, fontSize: 10)),
        trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 14),
        onTap: onTap,
      ),
    );
  }
}

class _CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text;
    if (newValue.selection.baseOffset == 0) return newValue;
    var buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      var nonZeroIndex = i + 1;
      if (nonZeroIndex % 4 == 0 && nonZeroIndex != text.length) {
        buffer.write(' ');
      }
    }
    var string = buffer.toString();
    return newValue.copyWith(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
    );
  }
}

class _CardExpiryInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text;
    if (newValue.selection.baseOffset == 0) return newValue;
    var buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      var nonZeroIndex = i + 1;
      if (nonZeroIndex == 2 && text.length > 2) {
        buffer.write('/');
      }
    }
    var string = buffer.toString();
    return newValue.copyWith(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
    );
  }
}
