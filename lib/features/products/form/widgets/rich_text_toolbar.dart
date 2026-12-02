import 'package:flutter/material.dart';

/// Next.js parity Rich Text Editor with HTML formatting toolbar (`<b>`, `<i>`, `<u>`, `<h2>`, `<ul>`, `<ol>`, `<a>`),
/// tag cleanup, and an inline formatted preview toggle.
class RichTextEditorBox extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hintText;
  final int minLines;

  const RichTextEditorBox({
    super.key,
    required this.controller,
    required this.onChanged,
    this.hintText = 'Detailed description covering craftsmanship, styling tips, feel, and comfort...',
    this.minLines = 5,
  });

  @override
  State<RichTextEditorBox> createState() => _RichTextEditorBoxState();
}

class _RichTextEditorBoxState extends State<RichTextEditorBox> {
  bool _previewMode = false;

  void _wrapSelection(String openTag, String closeTag, {String placeholder = 'text'}) {
    final text = widget.controller.text;
    final sel = widget.controller.selection;
    final start = sel.isValid && sel.start >= 0 ? sel.start : text.length;
    final end = sel.isValid && sel.end >= 0 ? sel.end : text.length;
    final lo = start <= end ? start : end;
    final hi = start <= end ? end : start;

    final selected = lo < hi ? text.substring(lo, hi) : placeholder;
    final replacement = '$openTag$selected$closeTag';
    final updated = text.replaceRange(lo, hi, replacement);

    widget.controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection(
        baseOffset: lo + openTag.length,
        extentOffset: lo + openTag.length + selected.length,
      ),
    );
    widget.onChanged(updated);
  }

  void _insertList({required bool ordered}) {
    final text = widget.controller.text;
    final sel = widget.controller.selection;
    final start = sel.isValid && sel.start >= 0 ? sel.start : text.length;
    final end = sel.isValid && sel.end >= 0 ? sel.end : text.length;
    final lo = start <= end ? start : end;
    final hi = start <= end ? end : start;

    final selected = lo < hi ? text.substring(lo, hi).trim() : '';
    final lines = selected.isEmpty
        ? ['List item']
        : selected.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final tag = ordered ? 'ol' : 'ul';
    final itemsHtml = lines.map((l) => '  <li>$l</li>').join('\n');
    final replacement = '<$tag>\n$itemsHtml\n</$tag>';
    final updated = text.replaceRange(lo, hi, replacement);

    widget.controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: lo + replacement.length),
    );
    widget.onChanged(updated);
  }

  Future<void> _insertLink() async {
    final sel = widget.controller.selection;
    final text = widget.controller.text;
    final lo = sel.isValid && sel.start >= 0 ? (sel.start <= sel.end ? sel.start : sel.end) : text.length;
    final hi = sel.isValid && sel.end >= 0 ? (sel.start <= sel.end ? sel.end : sel.start) : text.length;
    final initialLabel = lo < hi ? text.substring(lo, hi) : '';

    final urlCtrl = TextEditingController(text: 'https://');
    final labelCtrl = TextEditingController(text: initialLabel);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Insert Link', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(labelText: 'Destination URL', hintText: 'https://mababa.store/...'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(labelText: 'Link Text', hintText: 'Size Guide / Care Instructions'),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Insert')),
        ],
      ),
    );

    if (ok == true) {
      final url = urlCtrl.text.trim();
      final label = labelCtrl.text.trim().isNotEmpty ? labelCtrl.text.trim() : url;
      if (url.isNotEmpty) {
        final html = '<a href="$url" target="_blank" rel="noopener noreferrer">$label</a>';
        final updated = text.replaceRange(lo, hi, html);
        widget.controller.value = TextEditingValue(
          text: updated,
          selection: TextSelection.collapsed(offset: lo + html.length),
        );
        widget.onChanged(updated);
      }
    }

    urlCtrl.dispose();
    labelCtrl.dispose();
  }

  void _clearFormatting() {
    final text = widget.controller.text;
    final sel = widget.controller.selection;
    final hasSel = sel.isValid && sel.start >= 0 && sel.end > sel.start;
    if (hasSel) {
      final cleaned = text.substring(sel.start, sel.end).replaceAll(RegExp(r'<[^>]*>'), '');
      final updated = text.replaceRange(sel.start, sel.end, cleaned);
      widget.controller.value = TextEditingValue(
        text: updated,
        selection: TextSelection.collapsed(offset: sel.start + cleaned.length),
      );
      widget.onChanged(updated);
    } else {
      final cleaned = text.replaceAll(RegExp(r'<[^>]*>'), '');
      widget.controller.value = TextEditingValue(
        text: cleaned,
        selection: TextSelection.collapsed(offset: cleaned.length),
      );
      widget.onChanged(cleaned);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rawText = widget.controller.text;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.85)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
              border: Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.65))),
            ),
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _ToolbarButton(
                  icon: Icons.format_bold_rounded,
                  tooltip: 'Bold (<b>)',
                  onTap: _previewMode ? null : () => _wrapSelection('<b>', '</b>', placeholder: 'bold text'),
                ),
                _ToolbarButton(
                  icon: Icons.format_italic_rounded,
                  tooltip: 'Italic (<i>)',
                  onTap: _previewMode ? null : () => _wrapSelection('<i>', '</i>', placeholder: 'italic text'),
                ),
                _ToolbarButton(
                  icon: Icons.format_underline_rounded,
                  tooltip: 'Underline (<u>)',
                  onTap: _previewMode ? null : () => _wrapSelection('<u>', '</u>', placeholder: 'underlined text'),
                ),
                _ToolbarButton(
                  icon: Icons.title_rounded,
                  tooltip: 'Section Heading (<h2>)',
                  onTap: _previewMode ? null : () => _wrapSelection('<h2>', '</h2>\n', placeholder: 'Section Title'),
                ),
                Container(width: 1, height: 18, color: cs.outlineVariant.withValues(alpha: 0.7), margin: const EdgeInsets.symmetric(horizontal: 4)),
                _ToolbarButton(
                  icon: Icons.format_list_bulleted_rounded,
                  tooltip: 'Bullet List (<ul>)',
                  onTap: _previewMode ? null : () => _insertList(ordered: false),
                ),
                _ToolbarButton(
                  icon: Icons.format_list_numbered_rounded,
                  tooltip: 'Numbered List (<ol>)',
                  onTap: _previewMode ? null : () => _insertList(ordered: true),
                ),
                _ToolbarButton(
                  icon: Icons.link_rounded,
                  tooltip: 'Insert Link (<a>)',
                  onTap: _previewMode ? null : _insertLink,
                ),
                _ToolbarButton(
                  icon: Icons.format_clear_rounded,
                  tooltip: 'Strip HTML formatting',
                  onTap: _previewMode ? null : _clearFormatting,
                ),
                Container(width: 1, height: 18, color: cs.outlineVariant.withValues(alpha: 0.7), margin: const EdgeInsets.symmetric(horizontal: 4)),
                InkWell(
                  onTap: () => setState(() => _previewMode = !_previewMode),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _previewMode ? cs.primary : cs.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _previewMode ? cs.primary : cs.outlineVariant),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _previewMode ? Icons.edit_outlined : Icons.visibility_outlined,
                          size: 14,
                          color: _previewMode ? cs.onPrimary : cs.onSurface,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _previewMode ? 'Edit HTML' : 'Preview',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _previewMode ? cs.onPrimary : cs.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_previewMode)
            Container(
              constraints: const BoxConstraints(minHeight: 130),
              padding: const EdgeInsets.all(14),
              child: rawText.trim().isEmpty
                  ? Text('Nothing written yet.', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13, fontStyle: FontStyle.italic))
                  : _SimpleHtmlPreview(html: rawText),
            )
          else
            TextField(
              controller: widget.controller,
              minLines: widget.minLines,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                hintText: widget.hintText,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.all(14),
              ),
              onChanged: widget.onChanged,
            ),
        ],
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  const _ToolbarButton({
    required this.icon,
    required this.tooltip,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            icon,
            size: 17,
            color: onTap == null ? cs.onSurfaceVariant.withValues(alpha: 0.4) : cs.onSurface,
          ),
        ),
      ),
    );
  }
}

class _SimpleHtmlPreview extends StatelessWidget {
  final String html;

  const _SimpleHtmlPreview({required this.html});

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(fontSize: 13.5, height: 1.55, color: Theme.of(context).colorScheme.onSurface);
    final normalized = html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</(p|div|h1|h2|h3|ul|ol)>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ')
        .replaceAll(RegExp(r'</li>', caseSensitive: false), '\n');

    final spans = _parseInlineSpans(normalized, baseStyle);
    return SelectableText.rich(TextSpan(children: spans));
  }

  List<InlineSpan> _parseInlineSpans(String input, TextStyle base) {
    final tokenRegex = RegExp(r'<(/?)(b|strong|i|em|u|h2|a)(\s+[^>]*)?>', caseSensitive: false);
    final spans = <InlineSpan>[];
    bool bold = false;
    bool italic = false;
    bool underline = false;
    bool heading = false;
    bool link = false;
    int last = 0;

    void pushText(String raw) {
      if (raw.isEmpty) return;
      final clean = raw.replaceAll(RegExp(r'<[^>]+>'), '');
      if (clean.isEmpty) return;
      spans.add(TextSpan(
        text: clean,
        style: base.copyWith(
          fontSize: heading ? 16 : base.fontSize,
          fontWeight: (bold || heading) ? FontWeight.w800 : base.fontWeight,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          decoration: (underline || link) ? TextDecoration.underline : TextDecoration.none,
          color: link ? const Color(0xFF4F46E5) : base.color,
        ),
      ));
    }

    for (final m in tokenRegex.allMatches(input)) {
      if (m.start > last) {
        pushText(input.substring(last, m.start));
      }
      final closing = m.group(1) == '/';
      final tag = (m.group(2) ?? '').toLowerCase();
      switch (tag) {
        case 'b':
        case 'strong':
          bold = !closing;
        case 'i':
        case 'em':
          italic = !closing;
        case 'u':
          underline = !closing;
        case 'h2':
          heading = !closing;
        case 'a':
          link = !closing;
      }
      last = m.end;
    }
    if (last < input.length) {
      pushText(input.substring(last));
    }
    return spans;
  }
}
