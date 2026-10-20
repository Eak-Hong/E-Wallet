
import 'package:flutter/material.dart';

import 'utility_payment_screen.dart';

class WaterPaymentScreen extends StatelessWidget {
  const WaterPaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const UtilityPaymentScreen(
      utilityType: 'water',
      titleKey: 'water_bill',
    );
  }
}
