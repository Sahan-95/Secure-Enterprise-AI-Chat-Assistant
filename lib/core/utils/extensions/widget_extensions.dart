import 'package:flutter/material.dart';

extension WidgetExtensions on Widget {
  Widget withPadding(EdgeInsets padding) {
    return Padding(
      padding: padding,
      child: this,
    );
  }

  Widget centered() {
    return Center(
      child: this,
    );
  }

  Widget expanded() {
    return Expanded(
      child: this,
    );
  }

  Widget withFlexible({int flex = 1}) {
    return Flexible(
      flex: flex,
      child: this,
    );
  }
}
