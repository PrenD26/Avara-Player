import 'package:media_kit/media_kit.dart';

bool _ready = false;

/// Menyiapkan mesin media (libmpv) sekali saja. Panggil sebelum membuat
/// `Player`. Dipakai bersama oleh menu Musik dan menu Video.
void ensureMediaEngine() {
  if (_ready) return;
  MediaKit.ensureInitialized();
  _ready = true;
}
