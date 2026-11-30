// KODevUI still builds on Flutter's own Material, and its types don't mix with
// package:material_ui. Move to material_ui together with KODevUI.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'src/app.dart';

void main() => runApp(const KOracleApp());
