import 'package:material_ui/material_ui.dart';

/// Renders AI and chat text with lightweight Markdown formatting:
/// headings, bold, italic, bold+italic, strikethrough, inline code,
/// links, bullet lists, numbered lists (with indentation), blockquotes,
/// fenced code blocks, horizontal rules, and simple tables.
class FormattedMessageText extends StatelessWidget {
  const FormattedMessageText(
    this.text, {
    this.color = const Color(0xFF17324B),
    this.fontSize = 14.0,
    this.height = 1.45,
    this.accentColor = const Color(0xFF2F5D7E),
    this.highlightAiMention = false,
    super.key,
  });

  final String text;
  final Color color;
  final double fontSize;
  final double height;
  final Color accentColor;
  final bool highlightAiMention;

  @override
  Widget build(BuildContext context) {
    final normalized = text.replaceAll('\r\n', '\n').trimRight();
    if (normalized.isEmpty) {
      return const SizedBox.shrink();
    }

    final baseStyle = TextStyle(
      fontSize: fontSize,
      color: color,
      height: height,
    );

    final blocks = _parseBlocks(normalized);
    final children = <Widget>[];

    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      if (i > 0) {
        final prev = blocks[i - 1];
        children.add(SizedBox(height: _spacingBetween(prev, block)));
      }
      children.add(
        _BlockWidget(
          block: block,
          baseStyle: baseStyle,
          accentColor: accentColor,
          highlightAiMention: highlightAiMention,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  double _spacingBetween(_MdBlock prev, _MdBlock next) {
    if (prev is _ListItemBlock && next is _ListItemBlock) {
      return 4.0;
    }
    if (next is _HeadingBlock) {
      return 10.0;
    }
    return 8.0;
  }
}

// ---------------------------------------------------------------------------
// Block AST & Parser
// ---------------------------------------------------------------------------

sealed class _MdBlock {
  const _MdBlock();
}

class _ParagraphBlock extends _MdBlock {
  const _ParagraphBlock(this.text);
  final String text;
}

class _HeadingBlock extends _MdBlock {
  const _HeadingBlock(this.level, this.text);
  final int level;
  final String text;
}

class _ListItemBlock extends _MdBlock {
  const _ListItemBlock({
    required this.ordered,
    required this.marker,
    required this.indentLevel,
    required this.text,
  });

  final bool ordered;
  final String marker;
  final int indentLevel;
  final String text;
}

class _BlockquoteBlock extends _MdBlock {
  const _BlockquoteBlock(this.text);
  final String text;
}

class _CodeBlock extends _MdBlock {
  const _CodeBlock(this.code);
  final String code;
}

class _DividerBlock extends _MdBlock {
  const _DividerBlock();
}

class _TableBlock extends _MdBlock {
  const _TableBlock(this.headers, this.rows);
  final List<String> headers;
  final List<List<String>> rows;
}

final RegExp _headingRegex = RegExp(r'^(#{1,4})\s+(.+)$');
final RegExp _bulletRegex = RegExp(r'^(\s*)[-*+•]\s+(.+)$');
final RegExp _numberedRegex = RegExp(r'^(\s*)(\d+[.)])\s+(.+)$');
final RegExp _dividerRegex = RegExp(r'^(\s*)([-*_])\2{2,}\s*$');
final RegExp _blockquoteRegex = RegExp(r'^>\s?(.*)$');
final RegExp _tableSeparatorRegex = RegExp(r'^\s*\|?(\s*:?-{2,}:?\s*\|)+\s*:?-{2,}:?\s*\|?\s*$');

List<_MdBlock> _parseBlocks(String input) {
  final lines = input.split('\n');
  final blocks = <_MdBlock>[];
  final paragraphBuffer = <String>[];

  void flushParagraph() {
    if (paragraphBuffer.isNotEmpty) {
      blocks.add(_ParagraphBlock(paragraphBuffer.join('\n')));
      paragraphBuffer.clear();
    }
  }

  var i = 0;
  while (i < lines.length) {
    final line = lines[i];
    final trimmed = line.trim();

    // Fenced code block
    if (trimmed.startsWith('```')) {
      flushParagraph();
      final codeLines = <String>[];
      i++;
      while (i < lines.length && !lines[i].trim().startsWith('```')) {
        codeLines.add(lines[i]);
        i++;
      }
      if (i < lines.length && lines[i].trim().startsWith('```')) {
        i++;
      }
      blocks.add(_CodeBlock(codeLines.join('\n')));
      continue;
    }

    // Blank line
    if (trimmed.isEmpty) {
      flushParagraph();
      i++;
      continue;
    }

    // Horizontal rule
    if (_dividerRegex.hasMatch(line)) {
      flushParagraph();
      blocks.add(const _DividerBlock());
      i++;
      continue;
    }

    // Heading
    final headingMatch = _headingRegex.firstMatch(trimmed);
    if (headingMatch != null) {
      flushParagraph();
      final level = headingMatch.group(1)!.length;
      final content = headingMatch.group(2)!.trim();
      blocks.add(_HeadingBlock(level, content));
      i++;
      continue;
    }

    // Simple Markdown table (header + separator + rows)
    if (trimmed.contains('|') &&
        i + 1 < lines.length &&
        _tableSeparatorRegex.hasMatch(lines[i + 1])) {
      flushParagraph();
      final headers = _splitTableRow(trimmed);
      i += 2; // skip header & separator
      final rows = <List<String>>[];
      while (i < lines.length &&
          lines[i].trim().contains('|') &&
          lines[i].trim().isNotEmpty) {
        rows.add(_splitTableRow(lines[i].trim()));
        i++;
      }
      blocks.add(_TableBlock(headers, rows));
      continue;
    }

    // Blockquote (group consecutive > lines)
    final quoteMatch = _blockquoteRegex.firstMatch(line);
    if (quoteMatch != null) {
      flushParagraph();
      final quoteLines = <String>[quoteMatch.group(1)!.trimRight()];
      i++;
      while (i < lines.length) {
        final nextQuote = _blockquoteRegex.firstMatch(lines[i]);
        if (nextQuote == null) break;
        quoteLines.add(nextQuote.group(1)!.trimRight());
        i++;
      }
      blocks.add(_BlockquoteBlock(quoteLines.join('\n')));
      continue;
    }

    // Unordered list item
    final bulletMatch = _bulletRegex.firstMatch(line);
    if (bulletMatch != null) {
      flushParagraph();
      final leadingSpaces = bulletMatch.group(1)!.length;
      final indentLevel = (leadingSpaces ~/ 2).clamp(0, 3);
      final content = bulletMatch.group(2)!.trim();
      blocks.add(
        _ListItemBlock(
          ordered: false,
          marker: indentLevel == 0 ? '•' : '◦',
          indentLevel: indentLevel,
          text: content,
        ),
      );
      i++;
      continue;
    }

    // Ordered list item
    final numberedMatch = _numberedRegex.firstMatch(line);
    if (numberedMatch != null) {
      flushParagraph();
      final leadingSpaces = numberedMatch.group(1)!.length;
      final indentLevel = (leadingSpaces ~/ 2).clamp(0, 3);
      final marker = numberedMatch.group(2)!;
      final content = numberedMatch.group(3)!.trim();
      blocks.add(
        _ListItemBlock(
          ordered: true,
          marker: marker,
          indentLevel: indentLevel,
          text: content,
        ),
      );
      i++;
      continue;
    }

    // Regular paragraph line
    paragraphBuffer.add(line);
    i++;
  }

  flushParagraph();
  return blocks;
}

List<String> _splitTableRow(String row) {
  var trimmed = row.trim();
  if (trimmed.startsWith('|')) {
    trimmed = trimmed.substring(1);
  }
  if (trimmed.endsWith('|')) {
    trimmed = trimmed.substring(0, trimmed.length - 1);
  }
  return trimmed.split('|').map((cell) => cell.trim()).toList();
}

// ---------------------------------------------------------------------------
// Block Widgets
// ---------------------------------------------------------------------------

class _BlockWidget extends StatelessWidget {
  const _BlockWidget({
    required this.block,
    required this.baseStyle,
    required this.accentColor,
    required this.highlightAiMention,
  });

  final _MdBlock block;
  final TextStyle baseStyle;
  final Color accentColor;
  final bool highlightAiMention;

  @override
  Widget build(BuildContext context) {
    final baseColor = baseStyle.color ?? const Color(0xFF17324B);
    final isLightText = baseColor.computeLuminance() > 0.6;

    switch (block) {
      case _ParagraphBlock(:final text):
        return Text.rich(
          _parseInlineSpans(
            text,
            baseStyle: baseStyle,
            accentColor: accentColor,
            isLightText: isLightText,
            highlightAiMention: highlightAiMention,
          ),
        );

      case _HeadingBlock(:final level, :final text):
        final sizeDelta = switch (level) {
          1 => 4.0,
          2 => 2.5,
          3 => 1.5,
          _ => 0.5,
        };
        final headingStyle = baseStyle.copyWith(
          fontSize: (baseStyle.fontSize ?? 14.0) + sizeDelta,
          fontWeight: FontWeight.w700,
          height: 1.3,
        );
        return Text.rich(
          _parseInlineSpans(
            text,
            baseStyle: headingStyle,
            accentColor: accentColor,
            isLightText: isLightText,
            highlightAiMention: highlightAiMention,
          ),
        );

      case _ListItemBlock(
          :final ordered,
          :final marker,
          :final indentLevel,
          :final text,
        ):
        final startIndent = 8.0 + (indentLevel * 16.0);
        final markerColor = isLightText ? baseColor : accentColor;
        return Padding(
          padding: EdgeInsetsDirectional.only(start: startIndent),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: ordered ? 24.0 : 14.0),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6.0),
                  child: Text(
                    marker,
                    style: baseStyle.copyWith(
                      color: markerColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text.rich(
                  _parseInlineSpans(
                    text,
                    baseStyle: baseStyle,
                    accentColor: accentColor,
                    isLightText: isLightText,
                    highlightAiMention: highlightAiMention,
                  ),
                ),
              ),
            ],
          ),
        );

      case _BlockquoteBlock(:final text):
        final borderColor = isLightText
            ? baseColor.withValues(alpha: 0.65)
            : accentColor.withValues(alpha: 0.75);
        final bgColor = isLightText
            ? Colors.white.withValues(alpha: 0.10)
            : const Color(0xFFF6FAFF);
        return Container(
          width: double.infinity,
          padding: const EdgeInsetsDirectional.fromSTEB(12.0, 8.0, 10.0, 8.0),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: const BorderRadiusDirectional.only(
              topEnd: Radius.circular(8.0),
              bottomEnd: Radius.circular(8.0),
            ),
            border: BorderDirectional(
              start: BorderSide(color: borderColor, width: 3.0),
            ),
          ),
          child: Text.rich(
            _parseInlineSpans(
              text,
              baseStyle: baseStyle.copyWith(
                color: baseColor.withValues(alpha: 0.9),
                fontStyle: FontStyle.italic,
              ),
              accentColor: accentColor,
              isLightText: isLightText,
              highlightAiMention: highlightAiMention,
            ),
          ),
        );

      case _CodeBlock(:final code):
        final bgColor = isLightText
            ? Colors.black.withValues(alpha: 0.22)
            : const Color(0xFFF5F7FA);
        final borderColor = isLightText
            ? Colors.white.withValues(alpha: 0.18)
            : const Color(0xFFDDEBFF);
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12.0),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: borderColor, width: 1.0),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              code,
              style: baseStyle.copyWith(
                fontFamily: 'monospace',
                fontSize: (baseStyle.fontSize ?? 14.0) - 1.0,
                height: 1.4,
              ),
            ),
          ),
        );

      case _DividerBlock():
        return Divider(
          height: 12.0,
          thickness: 1.0,
          color: isLightText
              ? Colors.white.withValues(alpha: 0.25)
              : const Color(0xFFDDEBFF),
        );

      case _TableBlock(:final headers, :final rows):
        final borderColor = isLightText
            ? Colors.white.withValues(alpha: 0.25)
            : const Color(0xFFDDEBFF);
        final headerBg = isLightText
            ? Colors.white.withValues(alpha: 0.12)
            : const Color(0xFFF6FAFF);
        final colCount = headers.length;
        return ClipRRect(
          borderRadius: BorderRadius.circular(10.0),
          child: Table(
            border: TableBorder.all(color: borderColor, width: 1.0),
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                decoration: BoxDecoration(color: headerBg),
                children: [
                  for (var c = 0; c < colCount; c++)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 6.0,
                      ),
                      child: Text.rich(
                        _parseInlineSpans(
                          headers[c],
                          baseStyle: baseStyle.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: (baseStyle.fontSize ?? 14.0) - 0.5,
                          ),
                          accentColor: accentColor,
                          isLightText: isLightText,
                          highlightAiMention: highlightAiMention,
                        ),
                      ),
                    ),
                ],
              ),
              for (final row in rows)
                TableRow(
                  children: [
                    for (var c = 0; c < colCount; c++)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8.0,
                          vertical: 6.0,
                        ),
                        child: Text.rich(
                          _parseInlineSpans(
                            c < row.length ? row[c] : '',
                            baseStyle: baseStyle.copyWith(
                              fontSize: (baseStyle.fontSize ?? 14.0) - 0.5,
                            ),
                            accentColor: accentColor,
                            isLightText: isLightText,
                            highlightAiMention: highlightAiMention,
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        );
    }
  }
}

// ---------------------------------------------------------------------------
// Inline Parser
// ---------------------------------------------------------------------------

final RegExp _inlineTokenRegex = RegExp(
  r'(`[^`\n]+`)' // 1: inline code
  r'|(\*\*\*[^*\n]+?\*\*\*)' // 2: ***bold italic***
  r'|(___[^_\n]+?___)' // 3: ___bold italic___
  r'|(\*\*[^*\n]+?\*\*)' // 4: **bold**
  r'|(__[^_\n]+?__)' // 5: __bold__
  r'|(~~[^~\n]+?~~)' // 6: ~~strikethrough~~
  r'|(\[[^\]\n]+\]\([^\)\n]+\))' // 7: [label](url)
  r'|((?<!\*)\*(?!\s)[^*\n]+?(?<!\s)\*(?!\*))' // 8: *italic*
  r'|((?<![A-Za-z0-9_])_(?!\s)[^_\n]+?(?<!\s)_(?![A-Za-z0-9_]))' // 9: _italic_
  r'|(@aichef)', // 10: @aichef mention
  caseSensitive: false,
);

TextSpan _parseInlineSpans(
  String text, {
  required TextStyle baseStyle,
  required Color accentColor,
  required bool isLightText,
  required bool highlightAiMention,
}) {
  if (text.isEmpty) {
    return TextSpan(text: text, style: baseStyle);
  }

  final spans = <InlineSpan>[];
  var lastIndex = 0;

  for (final match in _inlineTokenRegex.allMatches(text)) {
    if (match.start > lastIndex) {
      spans.add(TextSpan(text: text.substring(lastIndex, match.start)));
    }

    final token = match.group(0)!;

    if (match.group(1) != null) {
      // `inline code`
      final codeText = token.substring(1, token.length - 1);
      spans.add(
        TextSpan(
          text: ' $codeText ',
          style: baseStyle.copyWith(
            fontFamily: 'monospace',
            fontSize: (baseStyle.fontSize ?? 14.0) - 1.0,
            backgroundColor: isLightText
                ? Colors.white.withValues(alpha: 0.16)
                : const Color(0xFFEAF2FA),
          ),
        ),
      );
    } else if (match.group(2) != null || match.group(3) != null) {
      // ***bold italic*** or ___bold italic___
      final inner = token.substring(3, token.length - 3);
      spans.add(
        _parseInlineSpans(
          inner,
          baseStyle: baseStyle.copyWith(
            fontWeight: FontWeight.w700,
            fontStyle: FontStyle.italic,
          ),
          accentColor: accentColor,
          isLightText: isLightText,
          highlightAiMention: highlightAiMention,
        ),
      );
    } else if (match.group(4) != null || match.group(5) != null) {
      // **bold** or __bold__
      final inner = token.substring(2, token.length - 2);
      spans.add(
        _parseInlineSpans(
          inner,
          baseStyle: baseStyle.copyWith(fontWeight: FontWeight.w700),
          accentColor: accentColor,
          isLightText: isLightText,
          highlightAiMention: highlightAiMention,
        ),
      );
    } else if (match.group(6) != null) {
      // ~~strikethrough~~
      final inner = token.substring(2, token.length - 2);
      spans.add(
        _parseInlineSpans(
          inner,
          baseStyle: baseStyle.copyWith(decoration: TextDecoration.lineThrough),
          accentColor: accentColor,
          isLightText: isLightText,
          highlightAiMention: highlightAiMention,
        ),
      );
    } else if (match.group(7) != null) {
      // [label](url)
      final closeBracket = token.indexOf('](');
      final label = token.substring(1, closeBracket);
      spans.add(
        TextSpan(
          text: label,
          style: baseStyle.copyWith(
            color: isLightText ? baseStyle.color : accentColor,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
          ),
        ),
      );
    } else if (match.group(8) != null || match.group(9) != null) {
      // *italic* or _italic_
      final inner = token.substring(1, token.length - 1);
      spans.add(
        _parseInlineSpans(
          inner,
          baseStyle: baseStyle.copyWith(fontStyle: FontStyle.italic),
          accentColor: accentColor,
          isLightText: isLightText,
          highlightAiMention: highlightAiMention,
        ),
      );
    } else if (match.group(10) != null) {
      // @aichef
      if (highlightAiMention) {
        spans.add(
          TextSpan(
            text: token,
            style: baseStyle.copyWith(
              color: const Color(0xFF1F6FC9),
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      } else {
        spans.add(TextSpan(text: token));
      }
    }

    lastIndex = match.end;
  }

  if (lastIndex < text.length) {
    spans.add(TextSpan(text: text.substring(lastIndex)));
  }

  return TextSpan(style: baseStyle, children: spans);
}
