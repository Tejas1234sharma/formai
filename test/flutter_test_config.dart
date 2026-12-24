import 'dart:async';

import 'package:google_fonts/google_fonts.dart';

/// Ensures widget tests never perform network requests when loading Inter.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  await testMain();
}
