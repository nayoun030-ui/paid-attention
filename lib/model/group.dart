library;

import 'dart:math';

import 'attendance.dart';

enum MateStatus { verified, unverified, locationOff, waiting }

class GroupMember {
  const GroupMember({
    required this.name,
    required this.weekRate,
    this.isMe = false,
    this.status = MateStatus.waiting,
    this.statusLine = '',
    this.rankTag,
    this.rankTagAlert = false,
    this.extraTag,
    this.fine = 0,
    this.waivers = 0,
  });

  final String name;
  final bool isMe;
  final double weekRate;
  final MateStatus status;
  final String statusLine;
  final String? rankTag;
  final bool rankTagAlert;
  final String? extraTag;
  final int fine;
  final int waivers;

  String get initial => isMe ? '나' : name.substring(0, 1);
  String get displayName => isMe ? '$name (나)' : name;
  bool get attendedToday => status == MateStatus.verified || status == MateStatus.unverified;
}

class FineLog {
  const FineLog(this.label, this.amount, {this.waived = false, this.mine = false});
  final String label;
  final int amount;
  final bool waived;
  final bool mine;
}

class Group {
  const Group({
    required this.name,
    required this.code,
    required this.ownerName,
    required this.members,
    this.fineAbsent = 1000,
    this.fineLate = 500,
    this.streakDays = 5,
    this.streakPins = const [false, true, false, true, false],
    this.piggyGoal = 20000,
    this.piggyGoalName = '치킨',
    this.weekLabel = '13주차',
    this.weekLogs = const [],
    this.createdByMe = false,
  });

  final String name;
  final String code;
  final String ownerName;
  final List<GroupMember> members;
  final int fineAbsent;
  final int fineLate;
  final int streakDays;
  final List<bool> streakPins;
  final int piggyGoal;
  final String piggyGoalName;
  final String weekLabel;
  final List<FineLog> weekLogs;
  final bool createdByMe;

  static const maxMembers = 4;

  GroupMember get me => members.firstWhere((m) => m.isMe);
  int get attendedToday => members.where((m) => m.attendedToday).length;
  int get piggyTotal => members.fold(0, (s, m) => s + m.fine);
  int get weekTotal => weekLogs.where((l) => !l.waived).fold(0, (s, l) => s + l.amount);
  String get fineRule => '결석 ${_won(fineAbsent)} · 지각 $fineLate원';

  List<GroupMember> get ranking => [...members]..sort((a, b) => b.weekRate.compareTo(a.weekRate));
}

String _won(int v) => v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

abstract class GroupRepository {
  Group? get current;

  Future<Group> create(String name, {required String myName});

  Future<Group?> preview(String code);

  Future<Group> join(String code, {required String myName});

  Future<void> leave();
}

class DemoGroupRepository implements GroupRepository {
  DemoGroupRepository(this.book) {
    final name = book.data.groupName;
    if (name != null) _current = _build(name: name, myName: myName, mine: book.data.groupMine, friends: true);
  }
  final AttendanceBook book;

  static const demoCode = 'K7Q2PA';
  static const myName = '나연';
  Group? _current;

  void _save() {
    book.data
      ..groupName = _current?.name
      ..groupMine = _current?.createdByMe ?? false;
    book.notifyChanged();
  }

  @override
  Group? get current => _current;

  List<GroupMember> _friends({required String myName, required bool includeFriends}) {
    final me = GroupMember(
      name: myName,
      isMe: true,
      weekRate: 0.94,
      status: MateStatus.waiting,
      statusLine: '다음 수업 13:00 · 지금 출석할 시간',
      rankTag: '지각 1',
      extraTag: '공결 1',
      fine: 1000,
      waivers: 2,
    );
    if (!includeFriends) return [me];
    return [
      const GroupMember(
        name: '민지',
        weekRate: 0.71,
        status: MateStatus.verified,
        statusLine: '10:03 출석 · 3교시',
        rankTag: '지금 결석 중',
        rankTagAlert: true,
        fine: 5400,
        waivers: 1,
      ),
      const GroupMember(
        name: '현우',
        weekRate: 1.0,
        status: MateStatus.unverified,
        statusLine: '09:05 출석 · 3교시',
        rankTag: '출석왕',
        fine: 4000,
      ),
      const GroupMember(
        name: '수빈',
        weekRate: 0.88,
        status: MateStatus.locationOff,
        statusLine: '다음 수업 15:00',
        rankTag: '미기록 2',
        fine: 2000,
      ),
      me,
    ];
  }

  Group _build({required String name, required String myName, required bool mine, required bool friends}) => Group(
    name: name,
    code: demoCode,
    ownerName: mine ? myName : '민지',
    createdByMe: mine,
    members: _friends(myName: myName, includeFriends: friends),
    weekLogs: const [
      FineLog('민지 · 결석 2', 2000),
      FineLog('민지 · 이번 주 증발왕', 1000),
      FineLog('현우 · 지각 1', 500),
      FineLog('나 · 지각 1', 500, waived: true, mine: true),
    ],
  );

  @override
  Future<Group> create(String name, {required String myName}) async {
    _current = _build(name: name, myName: myName, mine: true, friends: false);
    _save();
    return _current!;
  }

  Group friendsJoined() {
    _current = _build(name: _current!.name, myName: _current!.me.name, mine: true, friends: true);
    _save();
    return _current!;
  }

  @override
  Future<Group?> preview(String code) async {
    if (code.toUpperCase() != demoCode) return null;
    final g = _build(name: '성결 3총사', myName: '나연', mine: false, friends: true);
    return Group(name: g.name, code: g.code, ownerName: g.ownerName, members: g.members.where((m) => !m.isMe).toList());
  }

  @override
  Future<Group> join(String code, {required String myName}) async {
    _current = _build(name: '성결 3총사', myName: myName, mine: false, friends: true);
    _save();
    return _current!;
  }

  @override
  Future<void> leave() async {
    _current = null;
    _save();
  }

  static String newCode([Random? r]) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = r ?? Random();
    return List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
  }
}

DemoGroupRepository? _repo;

DemoGroupRepository groupsOf(AttendanceBook book) {
  if (_repo == null || !identical(_repo!.book, book)) _repo = DemoGroupRepository(book);
  return _repo!;
}
