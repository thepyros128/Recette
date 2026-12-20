import 'package:flutter/material.dart';

final RegExp _rtl = RegExp(r'[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]');
final RegExp _ltr = RegExp(r'[A-Za-z\u00C0-\u024F\u0370-\u03FF\u0400-\u04FF]');

/// Sens d'écriture d'après le premier caractère « fort » (hébreu → droite à gauche).
TextDirection directionOf(String text,
    {TextDirection fallback = TextDirection.ltr}) {
  for (final rune in text.runes) {
    final ch = String.fromCharCode(rune);
    if (_rtl.hasMatch(ch)) return TextDirection.rtl;
    if (_ltr.hasMatch(ch)) return TextDirection.ltr;
  }
  return fallback;
}

/// Texte qui s'affiche dans le bon sens (français ou hébreu).
class AutoDirText extends StatelessWidget {
  const AutoDirText(this.text,
      {super.key, this.style, this.maxLines, this.overflow});

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final dir = directionOf(text);
    return Text(
      text,
      textDirection: dir,
      textAlign: TextAlign.start,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// Champ de saisie qui passe automatiquement de gauche à droite à droite à gauche.
class AutoDirTextField extends StatefulWidget {
  const AutoDirTextField({
    super.key,
    required this.controller,
    this.focusNode,
    this.hintText,
    this.autofocus = false,
    this.onSubmitted,
    this.maxLength,
    this.textInputAction,
    this.decoration,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? hintText;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final int? maxLength;
  final TextInputAction? textInputAction;
  final InputDecoration? decoration;

  @override
  State<AutoDirTextField> createState() => _AutoDirTextFieldState();
}

class _AutoDirTextFieldState extends State<AutoDirTextField> {
  late TextDirection _dir;

  @override
  void initState() {
    super.initState();
    _dir = directionOf(widget.controller.text);
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    final d = directionOf(widget.controller.text);
    if (d != _dir) setState(() => _dir = d);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      textDirection: _dir,
      maxLength: widget.maxLength,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      decoration: widget.decoration ??
          InputDecoration(hintText: widget.hintText, counterText: ''),
    );
  }
}
