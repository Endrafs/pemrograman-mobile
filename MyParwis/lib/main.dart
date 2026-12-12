import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fvp/fvp.dart' as fvp;
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // `video_player` resmi tidak mendukung Linux desktop. FVP menyediakan
  // implementasi pengganti (libmdk + FFmpeg bawaan) khusus Linux, sehingga
  // hero video tetap autoplay/looping di aplikasi desktop. Platform lain
  // (Android/iOS/web) tetap memakai implementasi resmi.
  //
  // Dekoder dipaksa ke FFmpeg (software) karena driver GPU WSL 2 sering gagal
  // menyediakan VAAPI/Zink dan membuat proses crash saat video dimuat.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.linux) {
    fvp.registerWith(
      options: {
        'platforms': ['linux'],
        'video.decoders': ['FFmpeg'],
      },
    );
  }

  await initializeDateFormatting('id_ID');
  runApp(const MyParwisApp());
}
