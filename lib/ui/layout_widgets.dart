import 'package:flutter/material.dart';

import 'components.dart';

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
    padding: const EdgeInsets.only(top: 4, bottom: 14),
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
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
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
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: AnimatedContainer(
                  duration: duration,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: i == step ? pale : Colors.white,
                    border: Border.all(
                      color: i == step ? teal.withValues(alpha: .2) : line,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: i <= step ? forest : canvas,
                        child: i < step
                            ? const Icon(Icons.check, color: lime, size: 14)
                            : Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: i == step ? Colors.white : muted,
                                ),
                              ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ['The errand', 'Your budget', 'Secure payment'][i],
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.25,
                          fontWeight: i == step
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: i == step ? forest : muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: (step + 1) / 3),
          duration: duration,
          builder: (_, value, _) =>
              LinearProgressIndicator(value: value, minHeight: 3),
        ),
      ],
    );
  }
}
