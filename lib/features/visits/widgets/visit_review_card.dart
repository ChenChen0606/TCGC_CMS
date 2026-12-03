import 'package:flutter/material.dart';

import 'package:clinicmanagementsystem/features/visits/models/visit_details.dart';
import 'package:clinicmanagementsystem/features/visits/models/visit_service_summary.dart';
import 'package:clinicmanagementsystem/features/vitals/models/vitals.dart';
import 'package:clinicmanagementsystem/core/theme/app_colors.dart';

class VisitReviewLine {
  const VisitReviewLine.pair(this.label, this.value) : heading = null;
  const VisitReviewLine.heading(this.heading)
      : label = '',
        value = '';
  const VisitReviewLine.plain(this.value)
      : heading = null,
        label = '';

  final String? heading;

  final String label;
  final String value;
}

class VisitReviewRow extends StatelessWidget {
  const VisitReviewRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final shown = value.isEmpty ? '—' : value;
    const labelStyle = TextStyle(fontSize: 12.5, color: AppColors.textSub);
    const valueStyle = TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.textMain,
        height: 1.3);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: LayoutBuilder(builder: (context, c) {
        if (c.maxWidth < 300) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$label:', style: labelStyle),
              const SizedBox(height: 2),
              Text(shown, style: valueStyle),
            ],
          );
        }
        final labelWidth = (c.maxWidth * 0.34).clamp(120.0, 230.0).toDouble();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: labelWidth,
              child: Text('$label:', style: labelStyle),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(shown, style: valueStyle, softWrap: true),
            ),
          ],
        );
      }),
    );
  }
}

class VisitReviewText extends StatelessWidget {
  const VisitReviewText(this.value, {super.key});

  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text(
        value,
        style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMain,
            height: 1.3),
      ),
    );
  }
}

class VisitReviewCard extends StatelessWidget {
  const VisitReviewCard({
    super.key,
    required this.title,
    required this.lines,
    this.trailing,
  });

  final String title;
  final List<VisitReviewLine> lines;

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                      letterSpacing: 0.2),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 10),
          for (final line in lines) ...[
            if (line.heading != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 2),
                child: Text(
                  line.heading!.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: AppColors.textSub,
                  ),
                ),
              )
            else if (line.label.isEmpty)
              VisitReviewText(line.value)
            else
              VisitReviewRow(line.label, line.value),
          ],
        ],
      ),
    );
  }
}

List<VisitReviewLine> visitReviewLines(ServiceDraft draft, VisitVitals vitals,
    {bool canSeeRestricted = true}) {
  final sections =
      serviceSummary(draft, vitals, canSeeRestricted: canSeeRestricted);
  if (sections.isEmpty) {
    return const [
      VisitReviewLine.plain('Nothing entered on this service yet.')
    ];
  }
  final lines = <VisitReviewLine>[
    VisitReviewLine.pair('Status', draft.status.label),
  ];
  for (final section in sections) {
    if (section.title.trim().isNotEmpty) {
      lines.add(VisitReviewLine.heading(section.title));
    }
    for (final r in section.rows) {
      lines.add(r.label.isEmpty
          ? VisitReviewLine.plain(r.value)
          : VisitReviewLine.pair(r.label, r.value));
    }
  }
  return lines;
}

List<VisitReviewLine> visitReviewAnswerLines(
    ServiceDraft draft, VisitVitals vitals,
    {bool canSeeRestricted = true}) {
  final sections =
      serviceSummary(draft, vitals, canSeeRestricted: canSeeRestricted);
  if (sections.isEmpty) {
    return const [
      VisitReviewLine.plain('Nothing entered on this service yet.')
    ];
  }
  final lines = <VisitReviewLine>[];
  for (final section in sections) {
    if (section.title.trim().isNotEmpty) {
      lines.add(VisitReviewLine.heading(section.title));
    }
    for (final r in section.rows) {
      lines.add(r.label.isEmpty
          ? VisitReviewLine.plain(r.value)
          : VisitReviewLine.pair(r.label, r.value));
    }
  }
  return lines;
}

// ───────── Shared visit-detail dialog (Analytics + Records Booklet) ─────────

/// One group of label/value answers (e.g. "Measurement", "Findings").
class DetailSection {
  const DetailSection(this.title, this.rows);
  final String title;
  final List<DetailRow> rows;
}

class DetailRow {
  const DetailRow(this.label, this.value);
  final String label;
  final String value;
}

/// The simple white dialog used by Analytics and the Records Booklet:
/// header, scrolling body, footer.
class VisitDetailDialog extends StatefulWidget {
  const VisitDetailDialog({
    super.key,
    required this.header,
    required this.body,
    required this.footer,
  });

  final Widget header;
  final Widget body;
  final Widget footer;

  @override
  State<VisitDetailDialog> createState() => _VisitDetailDialogState();
}

class _VisitDetailDialogState extends State<VisitDetailDialog> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 740),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            widget.header,
            const Divider(color: AppColors.border, height: 1),
            Flexible(
              child: Scrollbar(
                controller: _scroll,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(24, 6, 24, 12),
                  child: widget.body,
                ),
              ),
            ),
            const Divider(color: AppColors.border, height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
              child: widget.footer,
            ),
          ],
        ),
      ),
    );
  }
}

/// Small coloured chip, e.g. "Not Recorded" / "Completed".
class VisitStatusPill extends StatelessWidget {
  const VisitStatusPill({super.key, required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

/// White header: coloured icon, name, category / ID chips, term, status, close.
class VisitDetailHeader extends StatelessWidget {
  const VisitDetailHeader({
    super.key,
    required this.name,
    required this.category,
    required this.accent,
    required this.onClose,
    this.id = '',
    this.term = '',
    this.status,
  });

  final String name;
  final String category;
  final String id;

  /// e.g. "AY 2026-2027 · 1st Semester"
  final String term;
  final Color accent;
  final Widget? status;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 12, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
                color: accent, borderRadius: BorderRadius.circular(12)),
            child: Icon(
              category == 'Student'
                  ? Icons.person_outline_rounded
                  : Icons.work_outline_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name.isEmpty ? 'Unnamed visitor' : name,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMain)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (category.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6)),
                        child: Text(category,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: accent)),
                      ),
                    if (id.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                            color: AppColors.bgAlt,
                            borderRadius: BorderRadius.circular(6)),
                        child: Text(id,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSub)),
                      ),
                    if (term.isNotEmpty)
                      Text(term,
                          style: const TextStyle(
                              fontSize: 12.5, color: AppColors.textSub)),
                    if (status != null) status!,
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded, color: AppColors.textSub),
            iconSize: 20,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

/// "icon  Title ———————" section heading (optional count badge).
class VisitSectionHeader extends StatelessWidget {
  const VisitSectionHeader(this.title,
      {super.key, required this.icon, this.count});
  final String title;
  final IconData icon;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Row(children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.textMain,
                letterSpacing: 0.3)),
        if (count != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count',
                style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary)),
          ),
        ],
        const SizedBox(width: 12),
        const Expanded(child: Divider(color: AppColors.border, height: 1)),
      ]),
    );
  }
}

/// "Morning (AM) visit · 7:55 AM – 7:55 AM" divider for multi-session days.
class VisitSessionBanner extends StatelessWidget {
  const VisitSessionBanner({
    super.key,
    required this.morning,
    required this.label,
    required this.times,
    this.topGap = 0,
  });
  final bool morning;
  final String label;
  final String times;
  final double topGap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: topGap + 18, bottom: 2),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: (morning ? AppColors.warning : AppColors.info)
                .withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(morning ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
                size: 15, color: morning ? AppColors.warning : AppColors.info),
            const SizedBox(width: 7),
            Text(label,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark)),
          ]),
        ),
        const SizedBox(width: 10),
        Text(times,
            style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSub)),
        const SizedBox(width: 12),
        const Expanded(child: Divider(color: AppColors.border, height: 1)),
      ]),
    );
  }
}

/// One service on a visit: title + status, then its answers as simple
/// "Label: value" rows grouped under small headings.
class VisitServiceCard extends StatelessWidget {
  const VisitServiceCard({
    super.key,
    required this.title,
    required this.status,
    required this.sections,
  });

  final String title;
  final String status;
  final List<DetailSection> sections;

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final s in sections)
        DetailSection(s.title, [
          for (final r in s.rows)
            if (r.label.trim().isNotEmpty || r.value.trim().isNotEmpty) r
        ])
    ].where((s) => s.rows.isNotEmpty).toList();

    final st = status.toLowerCase();
    final Color statusColor = st.contains('complete')
        ? AppColors.success
        : (st.contains('progress') ? AppColors.warning : AppColors.textSub);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark)),
            ),
            if (status.isNotEmpty)
              VisitStatusPill(label: status, color: statusColor),
          ]),
          const SizedBox(height: 6),
          if (shown.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text('No answers were recorded for this service.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSub)),
            )
          else
            for (final sec in shown) ...[
              if (sec.title.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 2),
                  child: Text(sec.title.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: AppColors.textSub)),
                ),
              for (final r in sec.rows) _row(r),
            ],
        ],
      ),
    );
  }

  static Widget _row(DetailRow r) {
    final label = r.label.trim();
    final v = r.value.trim().isEmpty ? '—' : r.value.trim();
    const labelStyle = TextStyle(fontSize: 12.5, color: AppColors.textSub);
    const valueStyle = TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.textMain,
        height: 1.3);
    if (label.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Text(v, style: valueStyle),
      );
    }
    final shownLabel = label.endsWith(':') ? label : '$label:';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: LayoutBuilder(builder: (context, c) {
        if (c.maxWidth < 320) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(shownLabel, style: labelStyle),
              const SizedBox(height: 2),
              Text(v, style: valueStyle),
            ],
          );
        }
        final w = (c.maxWidth * 0.4).clamp(130.0, 230.0).toDouble();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: w, child: Text(shownLabel, style: labelStyle)),
            const SizedBox(width: 12),
            Expanded(child: Text(v, style: valueStyle)),
          ],
        );
      }),
    );
  }
}

/// A titled two-column grid of label / value pairs (personal info, term
/// details, record info).
class VisitInfoCard extends StatelessWidget {
  const VisitInfoCard({
    super.key,
    required this.title,
    required this.icon,
    required this.rows,
    this.note,
  });
  final String title;
  final IconData icon;
  final List<DetailRow> rows;

  /// Small hint under the title (e.g. "Earliest record on file").
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VisitSectionHeader(title, icon: icon),
        if (note != null && note!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(note!,
              style: const TextStyle(
                  fontSize: 11.5,
                  fontStyle: FontStyle.italic,
                  color: AppColors.textSub)),
        ],
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth > 460 ? 2 : 1;
          const gap = 16.0;
          final w = (c.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(spacing: gap, runSpacing: 12, children: [
            for (final r in rows)
              SizedBox(
                width: w,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.label,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSub)),
                    const SizedBox(height: 2),
                    Text(r.value.trim().isEmpty ? '—' : r.value.trim(),
                        style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMain)),
                  ],
                ),
              ),
          ]);
        }),
      ],
    );
  }
}
