import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';

class TermsDocumentContent extends StatelessWidget {
  const TermsDocumentContent({super.key, required this.content});

  final String content;

  @override
  Widget build(BuildContext context) {
    final paragraphs = content
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Scrollbar(
          child: ListView.separated(
            key: const Key('terms-document-content'),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
            itemCount: paragraphs.length,
            separatorBuilder: (_, index) => SizedBox(
              height: _isSectionHeading(paragraphs[index]) ? 10 : 14,
            ),
            itemBuilder: (context, index) {
              final paragraph = paragraphs[index];
              if (index == 0) {
                return SelectableText(
                  paragraph,
                  style: GoogleFonts.hankenGrotesk(
                    fontSize: 20,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                );
              }
              if (_isSectionHeading(paragraph)) {
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SelectableText(
                    paragraph,
                    style: GoogleFonts.hankenGrotesk(
                      fontSize: 16,
                      height: 1.35,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                );
              }

              final isBullet = paragraph.startsWith('•');
              return Padding(
                padding: EdgeInsets.only(left: isBullet ? 8 : 0),
                child: SelectableText(
                  paragraph,
                  style: GoogleFonts.hankenGrotesk(
                    fontSize: 15,
                    height: 1.55,
                    color: AppColors.textPrimary,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  static bool _isSectionHeading(String text) {
    return text.startsWith('CLÁUSULA ') ||
        (text == text.toUpperCase() && RegExp(r'^\d+\.\s+').hasMatch(text));
  }
}
