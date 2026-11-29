import 'package:flutter/material.dart';

import '../services/study_auth_session.dart';
import '../services/study_storage.dart';

/// A session is permanently invalidated by the first different auth state.
mixin StudySession<T extends StatefulWidget> on State<T> {
  late final StudyAuthSnapshot sessionSnapshot;
  late final StudyAuthSession _session;
  String? get sessionUid => sessionSnapshot.uid;

  bool get sessionValid => mounted && _session.isValid(sessionSnapshot);

  void requireSession() {
    if (!sessionValid) throw StateError('로그인 사용자가 변경되었습니다.');
  }

  @override
  void initState() {
    super.initState();
    _session = StudyStorage.authSession;
    sessionSnapshot = _session.capture();
    _session.addListener(_onAuthChange);
  }

  void _onAuthChange() {
    if (mounted) setState(() {});
  }

  Widget sessionExpired() => const Scaffold(
    body: Center(child: Text('로그인 사용자가 변경되었습니다. 다시 시작해주세요.')),
  );

  @override
  void dispose() {
    _session.removeListener(_onAuthChange);
    super.dispose();
  }
}
