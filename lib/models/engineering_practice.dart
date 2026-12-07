import 'package:flutter/material.dart';

class PracticeTopic {
  const PracticeTopic(this.name, this.purpose, {this.details, this.priority = false});
  final String name;
  final String purpose;
  final String? details;
  final bool priority;
}

class PracticeSubject {
  const PracticeSubject(this.name, this.description, this.icon, this.topics);
  final String name;
  final String description;
  final IconData icon;
  final List<PracticeTopic> topics;
}

const engineeringSubjects = <PracticeSubject>[
  PracticeSubject('운영체제', '페이지 교체와 CPU 스케줄링', Icons.memory_outlined, [
    PracticeTopic('페이지 교체 알고리즘', '페이지 참조에 따른 교체 과정을 학습합니다.', details: 'FIFO · LRU · OPT · CLOCK', priority: true),
    PracticeTopic('CPU 스케줄링', '프로세스의 CPU 실행 순서를 학습합니다.', details: 'FCFS · SJF · SRTF · RR'),
  ]),
  PracticeSubject('컴퓨터구조', '진법, 캐시와 파이프라인', Icons.developer_board_outlined, [
    PracticeTopic('진법 변환', '수의 표현과 진법 간 변환을 학습합니다.'),
    PracticeTopic('캐시 메모리', '캐시의 동작과 메모리 접근을 학습합니다.'),
    PracticeTopic('파이프라인', '명령어 실행 단계와 흐름을 학습합니다.'),
  ]),
  PracticeSubject('알고리즘', '정렬, 탐색과 최단 경로', Icons.account_tree_outlined, [
    PracticeTopic('정렬 알고리즘', '데이터를 정렬하는 과정을 학습합니다.'),
    PracticeTopic('탐색 알고리즘', '원하는 데이터를 찾는 방법을 학습합니다.'),
    PracticeTopic('최단 경로', '그래프에서 최단 경로를 찾는 방법을 학습합니다.'),
  ]),
  PracticeSubject('네트워크', '서브넷, CRC와 라우팅', Icons.lan_outlined, [
    PracticeTopic('서브넷 계산', '주소와 네트워크 범위를 학습합니다.'),
    PracticeTopic('CRC', '오류 검출 과정을 학습합니다.'),
    PracticeTopic('라우팅', '네트워크 경로 선택을 학습합니다.'),
  ]),
  PracticeSubject('자료구조', '스택, 큐, 연결 리스트와 트리', Icons.data_object_outlined, [
    PracticeTopic('스택', '후입선출 자료 구조를 학습합니다.'),
    PracticeTopic('큐', '선입선출 자료 구조를 학습합니다.'),
    PracticeTopic('연결 리스트', '노드의 연결과 자료 관리를 학습합니다.'),
    PracticeTopic('트리', '계층적 자료 구조를 학습합니다.'),
  ]),
  PracticeSubject('시스템프로그래밍', '프로세스와 스레드', Icons.terminal_outlined, [
    PracticeTopic('프로세스', '프로그램 실행 단위를 학습합니다.'),
    PracticeTopic('스레드', '프로세스 내 실행 흐름을 학습합니다.'),
  ]),
];
