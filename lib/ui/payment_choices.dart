import 'package:flutter/material.dart';

import '../models/entities.dart';
import 'components.dart';

class PurchasePaymentChoices extends StatelessWidget {
  const PurchasePaymentChoices({
    super.key,
    required this.value,
    required this.amount,
    required this.onChanged,
  });
  final String value;
  final double amount;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'Purchase budget payment (pesos)',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 10),
      for (final option in ['GCash Simulation', 'Debit / Card Simulation']) ...[
        Semantics(
          checked: value == option,
          inMutuallyExclusiveGroup: true,
          child: Material(
            animationDuration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            color: value == option ? pale : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: value == option ? teal : line,
                width: value == option ? 1.5 : 1,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onChanged(option),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      option.startsWith('GCash')
                          ? Icons.phone_android_rounded
                          : Icons.credit_card_rounded,
                      size: 21,
                      color: teal,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            option,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '₱${money(amount)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: teal,
                            ),
                          ),
                          const Text(
                            'Development simulation',
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      value == option
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 20,
                      color: value == option ? teal : muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
      ],
    ],
  );
}
