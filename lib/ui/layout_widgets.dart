import 'package:flutter/material.dart';

import 'components.dart';
import 'design_tokens.dart';

class SectionHeading extends StatelessWidget {
  const SectionHeading(
    this.title, {
    super.key,
    required this.icon,
    this.subtitle,
  });
  final String title;
  final IconData icon;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 14),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: pale,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18, color: forest),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: const TextStyle(fontSize: 11, color: muted),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class RoutePreview extends StatelessWidget {
  const RoutePreview({
    super.key,
    required this.pickup,
    required this.destination,
    this.distance,
  });
  final String pickup, destination;
  final String? distance;
  Widget stop(String label, String address, IconData icon) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(icon, color: teal, size: 14),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 9,
                color: muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              address,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, height: 1.4, color: ink),
            ),
          ],
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: canvas,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: stop('Pickup', pickup, Icons.trip_origin)),
            if (distance != null) ...[
              const SizedBox(width: 8),
              Text(
                distance!,
                style: const TextStyle(
                  fontSize: 10,
                  color: teal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        stop('Deliver to', destination, Icons.location_on_outlined),
      ],
    ),
  );
}

class FormStepProgress extends StatelessWidget {
  const FormStepProgress({super.key, required this.step});
  final int step;
  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.duration(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 3; i++)
          Expanded(
            child: Semantics(
              selected: i == step,
              label: 'Step ${i + 1} of 3',
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: i == 0
                            ? const SizedBox()
                            : AnimatedContainer(
                                duration: duration,
                                curve: AppMotion.curve,
                                color: i <= step ? teal : line,
                                height: 2,
                              ),
                      ),
                      AnimatedContainer(
                        duration: duration,
                        curve: AppMotion.curve,
                        width: 28,
                        height: 28,
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == step
                              ? forest
                              : i < step
                              ? pale
                              : Colors.white,
                          border: Border.all(color: i <= step ? teal : line),
                        ),
                        alignment: Alignment.center,
                        child: i < step
                            ? const Icon(
                                Icons.check_rounded,
                                color: teal,
                                size: 17,
                              )
                            : FittedBox(
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: i == step ? Colors.white : muted,
                                  ),
                                ),
                              ),
                      ),
                      Expanded(
                        child: i == 2
                            ? const SizedBox()
                            : AnimatedContainer(
                                duration: duration,
                                curve: AppMotion.curve,
                                color: i < step ? teal : line,
                                height: 2,
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    ['The errand', 'Your budget', 'Secure payment'][i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      color: i == step ? ink : muted,
                      fontWeight: i == step ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
