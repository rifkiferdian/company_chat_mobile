import 'dart:io';

import 'package:flutter/painting.dart';

import 'media_store.dart';

ImageProvider<Object> localMediaImage(LocalMedia file) =>
    file.path == null ? MemoryImage(file.bytes!) : FileImage(File(file.path!));
