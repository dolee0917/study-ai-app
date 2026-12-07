import 'cpu_scheduling.dart';
import 'page_replacement.dart';

class AlgorithmOverview {
  const AlgorithmOverview({required this.name, required this.fullName, required this.koreanName,
    required this.category, required this.definition, required this.principle,
    required this.advantage, required this.limitation});
  final String name, fullName, koreanName, category, definition, principle, advantage, limitation;
}

const cpuAlgorithmOverviews = <CpuAlgorithm, AlgorithmOverview>{
  CpuAlgorithm.fcfs: AlgorithmOverview(name: 'FCFS', fullName: 'First Come, First Served', koreanName: '선입 선처리 스케줄링', category: '비선점형 CPU 스케줄링',
    definition: '먼저 도착한 프로세스부터 CPU를 할당하는 알고리즘입니다.',
    principle: '준비 큐의 도착 순서대로 실행하며, 선택된 프로세스는 완료될 때까지 CPU를 사용합니다.',
    advantage: '구현이 간단하고 도착 순서가 유지됩니다.', limitation: '긴 작업 뒤에 짧은 작업이 기다리면 평균 대기 시간이 길어질 수 있습니다.'),
  CpuAlgorithm.sjf: AlgorithmOverview(name: 'SJF', fullName: 'Shortest Job First', koreanName: '최단 작업 우선 스케줄링', category: '비선점형 CPU 스케줄링',
    definition: '준비 큐에 있는 프로세스 중 실행 시간이 가장 짧은 프로세스를 먼저 실행하는 알고리즘입니다.',
    principle: '실행 시간이 가장 짧은 프로세스를 선택하고, 해당 프로세스가 완료될 때까지 실행합니다.',
    advantage: '평균 대기 시간을 줄이는 데 유리합니다.', limitation: '실행 시간을 미리 알거나 추정해야 하며, 긴 작업은 기아 현상이 발생할 수 있습니다.'),
  CpuAlgorithm.srtf: AlgorithmOverview(name: 'SRTF', fullName: 'Shortest Remaining Time First', koreanName: '최소 잔여 시간 우선 스케줄링', category: '선점형 CPU 스케줄링',
    definition: '도착한 프로세스 중 남은 실행 시간이 가장 짧은 프로세스에 CPU를 할당합니다.',
    principle: '더 짧은 작업이 도착하면 현재 실행을 선점합니다. 남은 시간이 같으면 실행 중인 작업을 유지합니다.',
    advantage: '짧은 작업의 응답과 대기 시간을 줄이는 데 유리합니다.', limitation: '남은 실행 시간의 추정이 필요하며 긴 작업이 오래 기다릴 수 있습니다.'),
  CpuAlgorithm.rr: AlgorithmOverview(name: 'RR', fullName: 'Round Robin', koreanName: '라운드 로빈 스케줄링', category: '선점형 CPU 스케줄링',
    definition: '준비 큐를 순회하며 각 프로세스에 일정한 시간만큼 CPU를 할당합니다.',
    principle: '타임 퀀텀이 끝나면 미완료 작업을 큐 뒤로 보냅니다. 같은 시각에 도착한 작업을 먼저 큐에 넣습니다.',
    advantage: '여러 프로세스에 CPU 실행 기회를 나누어 응답성을 높일 수 있습니다.', limitation: '퀀텀이 작으면 교대가 잦고, 크면 FCFS에 가까워집니다. 이 시뮬레이션의 문맥 교환 비용은 0입니다.'),
};

const pageAlgorithmOverviews = <PageAlgorithm, AlgorithmOverview>{
  PageAlgorithm.fifo: AlgorithmOverview(name: 'FIFO', fullName: 'First In, First Out', koreanName: '선입 선출 페이지 교체', category: '페이지 교체 알고리즘',
    definition: '메모리에 가장 먼저 적재된 페이지를 교체합니다.',
    principle: '적재 순서를 유지하고 페이지가 적중해도 순서를 바꾸지 않습니다. 빈 프레임이 있으면 먼저 채웁니다.',
    advantage: '적재 순서만 관리하므로 구현이 간단합니다.', limitation: '자주 사용되는 오래된 페이지도 교체할 수 있습니다.'),
  PageAlgorithm.lru: AlgorithmOverview(name: 'LRU', fullName: 'Least Recently Used', koreanName: '최소 최근 사용 페이지 교체', category: '페이지 교체 알고리즘',
    definition: '가장 오랫동안 참조되지 않은 페이지를 교체합니다.',
    principle: '페이지가 적중할 때도 최근 참조 시점을 갱신하고 가장 오래된 참조를 선택합니다.',
    advantage: '최근에 사용한 페이지가 다시 사용될 가능성을 활용합니다.', limitation: '참조 순서나 시점을 계속 관리해야 합니다.'),
  PageAlgorithm.opt: AlgorithmOverview(name: 'OPT', fullName: 'Optimal Page Replacement', koreanName: '최적 페이지 교체', category: '페이지 교체 알고리즘',
    definition: '앞으로 가장 늦게 참조될 페이지를 교체합니다.',
    principle: '다시 참조되지 않는 페이지를 우선하며, 후보가 같으면 프레임 인덱스가 작은 것을 선택합니다.',
    advantage: '주어진 참조열에서 최소 페이지 부재 횟수의 비교 기준을 제공합니다.', limitation: '미래 참조열을 미리 알아야 하므로 일반적인 실제 운영에서는 직접 적용하기 어렵습니다.'),
  PageAlgorithm.clock: AlgorithmOverview(name: 'CLOCK', fullName: 'Clock page replacement', koreanName: '시계 페이지 교체', category: '페이지 교체 알고리즘',
    definition: '원형 포인터와 참조 비트로 교체할 프레임을 찾는 알고리즘입니다.',
    principle: '적중하면 참조 비트를 1로 설정합니다. 부재 시 포인터부터 탐색하며 1은 0으로 바꾸고, 빈 프레임이나 0에 적재한 뒤 포인터를 이동합니다.',
    advantage: '모든 참조 순서를 정밀하게 기록하지 않고 최근 사용 여부를 활용합니다.', limitation: '참조 비트는 정확한 최근 사용 순서를 나타내지 않으며 교체 시 여러 프레임을 탐색할 수 있습니다.'),
};
