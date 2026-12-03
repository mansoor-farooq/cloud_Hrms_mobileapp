import 'package:flutter/material.dart';

import '../../core/brand.dart';

class UiGalleryScreen extends StatelessWidget {
  const UiGalleryScreen({super.key});

  static const _directions = <_UiDirection>[
    _UiDirection(
      number: '01',
      name: 'Executive',
      tagline: 'Confident, focused and leadership-ready',
      bestFor: 'Management dashboard',
      accent: Color(0xFFB58A45),
      background: Color(0xFF162338),
      kind: _PreviewKind.executive,
    ),
    _UiDirection(
      number: '02',
      name: 'Minimal',
      tagline: 'Quiet space with maximum clarity',
      bestFor: 'Daily employee self-service',
      accent: Color(0xFF3159A8),
      background: Color(0xFFF2F5FA),
      kind: _PreviewKind.minimal,
    ),
    _UiDirection(
      number: '03',
      name: 'Glass',
      tagline: 'Soft depth with a modern premium feel',
      bestFor: 'Luxury employee experience',
      accent: Color(0xFF4E7D9F),
      background: Color(0xFFE5F0F4),
      kind: _PreviewKind.glass,
    ),
    _UiDirection(
      number: '04',
      name: 'Bento',
      tagline: 'Fast scanning through modular actions',
      bestFor: 'Power users and operations',
      accent: Color(0xFF8E5B9E),
      background: Color(0xFFF7F2FA),
      kind: _PreviewKind.bento,
    ),
    _UiDirection(
      number: '05',
      name: 'Timeline',
      tagline: 'A guided flow for workday activity',
      bestFor: 'Attendance and approvals',
      accent: Color(0xFF3B806F),
      background: Color(0xFFF0F7F5),
      kind: _PreviewKind.timeline,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('5 UI directions')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        children: [
          Text('Choose the visual language',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 7),
          Text(
            'These are five premium directions for the same HRMS workflow. Tap any card to inspect the full concept.',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: const Color(0xFF7A8598), height: 1.35),
          ),
          const SizedBox(height: 22),
          ..._directions.map((direction) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _UiDirectionCard(direction: direction),
              )),
        ],
      ),
    );
  }
}

enum _PreviewKind { executive, minimal, glass, bento, timeline }

class _UiDirection {
  const _UiDirection({
    required this.number,
    required this.name,
    required this.tagline,
    required this.bestFor,
    required this.accent,
    required this.background,
    required this.kind,
  });

  final String number;
  final String name;
  final String tagline;
  final String bestFor;
  final Color accent;
  final Color background;
  final _PreviewKind kind;
}

class _UiDirectionCard extends StatelessWidget {
  const _UiDirectionCard({required this.direction});

  final _UiDirection direction;

  void _showPreview(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _UiDirectionSheet(direction: direction),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Preview ${direction.name} UI style',
      child: GestureDetector(
        onTap: () => _showPreview(context),
        child: Container(
          decoration: BoxDecoration(
            color: direction.background,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: direction.accent.withOpacity(.14)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                child: Row(
                  children: [
                    Text(direction.number,
                        style: TextStyle(
                            color: direction.accent,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(direction.name,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w900)),
                    ),
                    Icon(Icons.open_in_new_rounded,
                        size: 19, color: direction.accent),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(direction.tagline,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: const Color(0xFF69778D))),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                child: _UiPreview(direction: direction, compact: true),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 17),
                child: Row(
                  children: [
                    Icon(Icons.stars_rounded,
                        size: 17, color: direction.accent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('Best for: ${direction.bestFor}',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                    Text('Preview',
                        style: TextStyle(
                            color: direction.accent,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UiDirectionSheet extends StatelessWidget {
  const _UiDirectionSheet({required this.direction});

  final _UiDirection direction;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.only(top: 34),
        decoration: const BoxDecoration(
          color: Color(0xFFF7F9FC),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                      color: const Color(0xFFCBD3DF),
                      borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 20),
              Text('${direction.number}  ${direction.name}',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Text(direction.tagline,
                  style: const TextStyle(color: Color(0xFF6C7A8E))),
              const SizedBox(height: 18),
              _UiPreview(direction: direction),
              const SizedBox(height: 18),
              Text('Best for',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(direction.bestFor,
                  style: const TextStyle(color: Color(0xFF6C7A8E))),
            ],
          ),
        ),
      ),
    );
  }
}

class _UiPreview extends StatelessWidget {
  const _UiPreview({required this.direction, this.compact = false});

  final _UiDirection direction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final height = compact ? 158.0 : 270.0;
    return Container(
      height: height,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: direction.background,
        borderRadius: BorderRadius.circular(22),
      ),
      child: switch (direction.kind) {
        _PreviewKind.executive => _ExecutivePreview(compact: compact),
        _PreviewKind.minimal => _MinimalPreview(compact: compact),
        _PreviewKind.glass => _GlassPreview(compact: compact),
        _PreviewKind.bento => _BentoPreview(compact: compact),
        _PreviewKind.timeline => _TimelinePreview(compact: compact),
      },
    );
  }
}

class _PreviewTopBar extends StatelessWidget {
  const _PreviewTopBar({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BrandMark(size: 28, showWordmark: false),
        const SizedBox(width: 8),
        Text('c2eHRMS',
            style: TextStyle(
                color: dark ? Colors.white : const Color(0xFF18253A),
                fontWeight: FontWeight.w900)),
        const Spacer(),
        Icon(Icons.notifications_none_rounded,
            size: 19, color: dark ? Colors.white70 : const Color(0xFF627087)),
      ],
    );
  }
}

class _ExecutivePreview extends StatelessWidget {
  const _ExecutivePreview({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
            colors: [Color(0xFF162338), Color(0xFF31517F)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PreviewTopBar(dark: true),
          const Spacer(),
          const Text('Good morning', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 4),
          Text('Your workday, elevated.',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 16 : 25,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                    color: const Color(0xFFE3C47D).withOpacity(.18),
                    borderRadius: BorderRadius.circular(20)),
                child: const Text('Attendance ready',
                    style: TextStyle(
                        color: Color(0xFFE3C47D),
                        fontWeight: FontWeight.w700,
                        fontSize: 11)),
              ),
              const Spacer(),
              const Icon(Icons.arrow_forward_rounded,
                  color: Color(0xFFE3C47D), size: 20),
            ],
          ),
        ],
      ),
    );
  }
}

class _MinimalPreview extends StatelessWidget {
  const _MinimalPreview({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PreviewTopBar(dark: false),
          SizedBox(height: compact ? 18 : 35),
          Text('Today',
              style: TextStyle(
                  color: const Color(0xFF18253A),
                  fontSize: compact ? 17 : 27,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          const Text('One calm view of your workday',
              style: TextStyle(color: Color(0xFF76859A))),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE0E6EF))),
                  child: const Text('Check in',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 10),
              const Icon(Icons.arrow_forward_rounded, color: Color(0xFF3159A8)),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassPreview extends StatelessWidget {
  const _GlassPreview({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
            colors: [Color(0xFFB8D8E2), Color(0xFFE7F2F0)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PreviewTopBar(dark: false),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.55),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(.75)),
            ),
            child: Row(
              children: [
                const Icon(Icons.fingerprint_rounded,
                    color: Color(0xFF356C7E), size: 28),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Location-secure attendance',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                ),
                if (!compact)
                  const Icon(Icons.arrow_forward_rounded,
                      color: Color(0xFF356C7E)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BentoPreview extends StatelessWidget {
  const _BentoPreview({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          const _PreviewTopBar(dark: false),
          const SizedBox(height: 14),
          Expanded(
            child: GridView.count(
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: compact ? 2.2 : 1.65,
              children: const [
                _BentoTile(
                    'Attendance', Icons.fingerprint_rounded, Color(0xFFDDE8FF)),
                _BentoTile(
                    'Leave', Icons.event_available_outlined, Color(0xFFF0E1F5)),
                _BentoTile(
                    'Expenses', Icons.receipt_long_outlined, Color(0xFFF8EBD6)),
                _BentoTile(
                    'Payslip', Icons.payments_outlined, Color(0xFFDCEFEA)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BentoTile extends StatelessWidget {
  const _BentoTile(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(17)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 20, color: const Color(0xFF23344E)),
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: Color(0xFF23344E))),
        ],
      ),
    );
  }
}

class _TimelinePreview extends StatelessWidget {
  const _TimelinePreview({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('Check-in', Icons.fingerprint_rounded),
      ('Leave request', Icons.event_available_outlined),
      ('Payslip', Icons.payments_outlined),
    ];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PreviewTopBar(dark: false),
          const SizedBox(height: 12),
          Text('Your workday flow',
              style: TextStyle(
                  fontSize: compact ? 16 : 24, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          ...steps.asMap().entries.map((entry) {
            final isLast = entry.key == steps.length - 1;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Icon(entry.value.$2,
                        size: 20, color: const Color(0xFF3B806F)),
                    if (!isLast)
                      Container(
                          width: 1,
                          height: compact ? 14 : 22,
                          color: const Color(0xFFA9D2C7)),
                  ],
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(entry.value.$1,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
