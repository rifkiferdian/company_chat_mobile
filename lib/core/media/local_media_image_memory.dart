import 'package:flutter/painting.dart';

import 'media_store.dart';

ImageProvider<Object> localMediaImage(LocalMedia file) =>
    MemoryImage(file.bytes!);
