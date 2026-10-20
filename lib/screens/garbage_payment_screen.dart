
import 'package:flutter/material.dart';

import 'utility_payment_screen.dart';

class GarbagePaymentScreen extends StatelessWidget {
  const GarbagePaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const UtilityPaymentScreen(
      utilityType: 'garbage',
      titleKey: 'garbage_bill',
    );
  }
}
