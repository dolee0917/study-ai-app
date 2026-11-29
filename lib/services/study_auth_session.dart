import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class StudyAuthSnapshot {
  const StudyAuthSnapshot(this.uid, this.version);
  final String? uid;
  final int version;
}

/// One subscription for the lifetime of the app's Dart isolate.
class StudyAuthSession extends ChangeNotifier {
  StudyAuthSession(this._currentUid, Stream<User?> authChanges)
      : _lastUid = _currentUid() {
    _subscription = authChanges.listen((user) {
      if (user?.uid != _lastUid) {
        _lastUid = user?.uid;
        _version++;
        notifyListeners();
      }
    }, onError: (Object error) {
      _version++;
      _failed = true;
      notifyListeners();
    });
  }

  final String? Function() _currentUid;
  late final StreamSubscription<User?> _subscription;
  String? _lastUid;
  int _version = 0;
  bool _failed = false;
  bool _disposed = false;

  StudyAuthSnapshot capture() {
    final uid = _currentUid();
    if (_failed) throw StateError('인증 상태를 확인할 수 없습니다.');
    if (uid != _lastUid) {
      _lastUid = uid;
      _version++;
      scheduleMicrotask(() {
        if (!_disposed) notifyListeners();
      });
    }
    return StudyAuthSnapshot(uid, _version);
  }

  bool isValid(StudyAuthSnapshot snapshot) => !_failed &&
      snapshot.uid != null && snapshot.version == _version &&
      snapshot.uid == _currentUid();

  void check(StudyAuthSnapshot snapshot) {
    if (!isValid(snapshot)) throw StateError('로그인 사용자가 변경되었습니다.');
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}
