import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/utils/constants/app_colors.dart';
import '../../../core/utils/constants/app_constants.dart';
import '../../../core/utils/constants/app_text_styles.dart';

/// A reusable OTP input composed of individual digit boxes.
///
/// [length] controls how many boxes are shown (default 4).
/// [onChanged] is called with the full code whenever it changes.
/// [onCompleted] is called once all boxes are filled.
class OtpInputField extends StatefulWidget {
  const OtpInputField({
    super.key,
    this.length = 4,
    this.onChanged,
    this.onCompleted,
  });

  final int length;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;

  @override
  State<OtpInputField> createState() => OtpInputFieldState();
}

/// Public state for [OtpInputField] so parents can drive it via a [GlobalKey]
/// (e.g. to clear the boxes when the server rejects the submitted OTP).
class OtpInputFieldState extends State<OtpInputField> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  final List<String> _values = [];

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      widget.length,
      (_) => TextEditingController(),
    );
    _focusNodes = List.generate(
      widget.length,
      (_) => FocusNode(),
    );
    _values.addAll(List.filled(widget.length, ''));
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _code => _values.join();

  /// Clears every box and returns focus to the first one.
  ///
  /// Exposed via a [GlobalKey] so the parent dialog can reset the input when
  /// the server rejects the submitted OTP.
  void clear() {
    setState(() {
      for (var i = 0; i < widget.length; i++) {
        _values[i] = '';
        _controllers[i].clear();
      }
    });
    widget.onChanged?.call('');
    _focusNodes.first.requestFocus();
  }

  void _onChanged(int index, String value) {
    final digit = value.isNotEmpty ? value.substring(value.length - 1) : '';

    setState(() {
      _values[index] = digit;
      _controllers[index].text = digit;
      _controllers[index].selection = TextSelection.fromPosition(
        TextPosition(offset: digit.length),
      );
    });

    widget.onChanged?.call(_code);

    if (digit.isNotEmpty && index < widget.length - 1) {
      _focusNodes[index + 1].requestFocus();
    }

    if (!_values.contains('')) {
      widget.onCompleted?.call(_code);
    }
  }

  void _onKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      if (event.logicalKey == LogicalKeyboardKey.backspace) {
        if (_values[index].isEmpty && index > 0) {
          _focusNodes[index - 1].requestFocus();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;

        const maxBoxSize = 46.0;
        const minBoxSize = 36.0;
        const gap = 8.0;

        final totalGap = gap * (widget.length - 1);
        final boxSize = ((availableWidth - totalGap) / widget.length)
            .clamp(minBoxSize, maxBoxSize);
        final fontSize = boxSize * 0.55;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.length, (index) {
            return Padding(
              padding: EdgeInsets.only(
                right: index < widget.length - 1 ? gap : 0,
              ),
              child: SizedBox(
                width: boxSize,
                height: boxSize,
                child: Focus(
                  onKeyEvent: (_, event) {
                    _onKeyEvent(index, event);
                    return KeyEventResult.ignored;
                  },
                  child: TextField(
                    controller: _controllers[index],
                    focusNode: _focusNodes[index],
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(1),
                    ],
                    style: AppTextStyles.headingMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: fontSize,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.background,
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppConstants.smallRadius),
                        borderSide: const BorderSide(
                          color: AppColors.inputBorder,
                          width: 1.5,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppConstants.smallRadius),
                        borderSide: const BorderSide(
                          color: AppColors.inputBorder,
                          width: 1.5,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppConstants.smallRadius),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                    onChanged: (value) => _onChanged(index, value),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
