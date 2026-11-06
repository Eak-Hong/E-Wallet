
import 'package:flutter/material.dart';

import 'utility_payment_screen.dart';

class ElectricityPaymentScreen extends StatelessWidget {
  const ElectricityPaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const UtilityPaymentScreen(
      utilityType: 'electricity',
      titleKey: 'electricity_bill',
    );
  }
}
