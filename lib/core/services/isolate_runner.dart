import 'dart:async';
import 'package:flutter/foundation.dart';

typedef ComputeCallback<P, R> = FutureOr<R> Function(P message);

class IsolateRunner {
  const IsolateRunner._();

  static Future<R> run<P, R>(ComputeCallback<P, R> callback, P payload) {
    return compute<P, R>(callback, payload);
  }
}
