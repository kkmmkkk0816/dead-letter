import 'dart:math';
import 'package:flutter/material.dart';

void main() => runApp(const DeadLetterApp());

class DeadLetterApp extends StatelessWidget {
  const DeadLetterApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'DEAD LETTER',
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF101014),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF9C343F),
        brightness: Brightness.dark,
      ),
      fontFamily: 'Roboto',
      useMaterial3: true,
    ),
    home: const BattleScreen(),
  );
}

enum Sin { wrath, gloom, sloth, pride }

extension SinInfo on Sin {
  String get label => switch (this) {
    Sin.wrath => '분노',
    Sin.gloom => '우울',
    Sin.sloth => '나태',
    Sin.pride => '오만',
  };
  Color get color => switch (this) {
    Sin.wrath => const Color(0xFFE35A55),
    Sin.gloom => const Color(0xFF648BBE),
    Sin.sloth => const Color(0xFFB5A15B),
    Sin.pride => const Color(0xFFB18ACB),
  };
}

class Skill {
  final String name;
  final int power;
  final int coins;
  final int coinPower;
  final Sin sin;
  final String description;
  const Skill(this.name, this.power, this.coins, this.coinPower, this.sin, this.description);
}

class Fighter {
  final String name;
  final String epithet;
  final Color accent;
  final List<Skill> skills;
  int hp;
  final int maxHp;
  int sanity;
  int speed;
  Fighter({
    required this.name, required this.epithet, required this.accent,
    required this.skills, this.hp = 40, this.maxHp = 40, this.sanity = 0, this.speed = 3,
  });
}

const skills = [
  Skill('녹슨 맹세', 5, 2, 3, Sin.wrath, '낮은 위력. 두 번의 동전으로 압박한다.'),
  Skill('침묵의 탄환', 7, 1, 5, Sin.gloom, '안정적인 단일 공격.'),
  Skill('마지막 배달', 4, 3, 2, Sin.pride, '위력은 낮지만 동전이 세 개다.'),
];

class BattleScreen extends StatefulWidget {
  const BattleScreen({super.key});
  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen> {
  final random = Random();
  late Fighter player;
  late Fighter enemy;
  int turn = 1;
  int selected = 0;
  bool busy = false;
  bool won = false;
  bool lost = false;
  final List<String> log = [];

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    player = Fighter(
      name: '윤서', epithet: '회수부 3과', accent: const Color(0xFFB34B52),
      skills: skills,
    );
    enemy = Fighter(
      name: '봉인된 우편배달부', epithet: '도시 외곽의 잔향',
      accent: const Color(0xFF73818B),
      skills: const [
        Skill('찢어진 송장', 5, 2, 2, Sin.gloom, '불길한 종이 조각이 날아든다.'),
        Skill('배달 완료', 8, 1, 4, Sin.wrath, '무거운 일격.'),
      ],
      hp: 52, maxHp: 52, speed: 3,
    );
    turn = 1; selected = 0; busy = false; won = false; lost = false;
    log
      ..clear()
      ..add('제1구역 — 폐쇄된 우편 터미널')
      ..add('적의 움직임을 읽고, 합에서 승리하라.');
  }

  int _rollSkill(Skill s, int sanity) {
    int total = s.power;
    for (int i = 0; i < s.coins; i++) {
      final chance = (0.5 + sanity / 200).clamp(0.05, 0.95);
      if (random.nextDouble() < chance) total += s.coinPower;
    }
    return total;
  }

  Future<void> _act() async {
    if (busy || won || lost) return;
    setState(() => busy = true);
    final chosen = player.skills[selected];
    final enemySkill = enemy.skills[random.nextInt(enemy.skills.length)];
    final playerSpeed = player.speed + random.nextInt(4);
    final enemySpeed = enemy.speed + random.nextInt(4);
    final playerPower = _rollSkill(chosen, player.sanity);
    final enemyPower = _rollSkill(enemySkill, 0);

    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() {
      log.add('턴 $turn · 윤서 속도 $playerSpeed / 적 속도 $enemySpeed');
      if (playerSpeed >= enemySpeed) {
        log.add('합 발생! ${chosen.name} $playerPower vs ${enemySkill.name} $enemyPower');
        if (playerPower >= enemyPower) {
          final damage = playerPower + (player.sanity ~/ 20);
          enemy.hp = max(0, enemy.hp - damage);
          player.sanity = min(45, player.sanity + 5);
          log.add('합 승리 — 적에게 $damage 피해!');
        } else {
          final damage = max(1, enemyPower ~/ 2);
          player.hp = max(0, player.hp - damage);
          player.sanity = max(-45, player.sanity - 8);
          log.add('합 패배 — 윤서가 $damage 피해를 받았다.');
        }
      } else {
        log.add('적의 속도가 더 빠르다. 적의 공격이 먼저 적중한다.');
        player.hp = max(0, player.hp - max(1, enemyPower ~/ 2));
        if (player.hp > 0) {
          enemy.hp = max(0, enemy.hp - max(1, playerPower ~/ 2));
          log.add('윤서의 반격이 적중했다.');
        }
      }
      if (enemy.hp <= 0) {
        won = true;
        log.add('전투 종료 — 봉인된 우편배달부를 제압했다.');
      } else if (player.hp <= 0) {
        lost = true;
        log.add('전투 불능 — 작전이 중단되었다.');
      } else {
        turn++;
        player.speed = 3 + random.nextInt(3);
        enemy.speed = 3 + random.nextInt(3);
      }
      busy = false;
    });
  }

  Widget _health(Fighter f) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(f.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        Text('${f.hp}/${f.maxHp}', style: const TextStyle(color: Colors.white70)),
      ]),
      const SizedBox(height: 7),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: f.hp / f.maxHp, minHeight: 9,
          backgroundColor: Colors.white12, color: f.accent,
        ),
      ),
    ],
  );

  Widget _fighterPanel(Fighter f, {required bool isEnemy}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF1B1B22),
      border: Border.all(color: f.accent.withOpacity(.6)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          width: 54, height: 64,
          decoration: BoxDecoration(
            color: f.accent.withOpacity(.16),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: f.accent.withOpacity(.8)),
          ),
          child: Icon(isEnemy ? Icons.mark_email_unread : Icons.person,
            size: 30, color: f.accent),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(f.epithet, style: const TextStyle(color: Colors.white54, fontSize: 11)),
          Text(f.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text('속도 ${f.speed} · ${isEnemy ? '적대 개체' : '정신력 ${f.sanity}'}',
            style: const TextStyle(color: Colors.white60, fontSize: 12)),
        ])),
      ]),
      const SizedBox(height: 14),
      _health(f),
    ]),
  );

  Widget _skillCard(int index) {
    final s = player.skills[index];
    final active = selected == index;
    return InkWell(
      onTap: busy || won || lost ? null : () => setState(() => selected = index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active ? s.sin.color.withOpacity(.2) : const Color(0xFF1B1B22),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? s.sin.color : Colors.white24, width: active ? 2 : 1),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.sin.label, style: TextStyle(color: s.sin.color, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 7),
          Text('기본 위력 ${s.power}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Text('동전 ${s.coins}개 · +${s.coinPower}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ended = won || lost;
    return Scaffold(
      appBar: AppBar(
        title: const Text('DEAD LETTER', style: TextStyle(letterSpacing: 3, fontWeight: FontWeight.w900)),
        centerTitle: true,
        backgroundColor: const Color(0xFF17171D),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('기록되지 않은 의뢰', style: TextStyle(color: Colors.white70)),
              Text('TURN ${turn.toString().padLeft(2, '0')}',
                style: const TextStyle(letterSpacing: 2, color: Color(0xFFCB8585))),
            ]),
            const SizedBox(height: 12),
            _fighterPanel(enemy, isEnemy: true),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Center(child: Text('VS', style: TextStyle(
                color: Color(0xFFB34B52), fontWeight: FontWeight.w900, letterSpacing: 5))),
            ),
            _fighterPanel(player, isEnemy: false),
            const SizedBox(height: 20),
            const Text('사용할 스킬 선택', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),
            SizedBox(
              height: 128,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: player.skills.length,
                separatorBuilder: (_, __) => const SizedBox(width: 9),
                itemBuilder: (_, i) => _skillCard(i),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: busy || ended ? null : _act,
                icon: Icon(busy ? Icons.hourglass_top : Icons.flash_on),
                label: Text(busy ? '충돌 계산 중...' : '선택한 스킬로 공격'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF8F303B),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            if (ended) ...[
              const SizedBox(height: 10),
              FilledButton.tonal(
                onPressed: () => setState(_reset),
                child: const Text('전투 다시 시작'),
              ),
              const SizedBox(height: 6),
              Center(child: Text(won ? '작전 성공' : '작전 실패',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold,
                  color: won ? const Color(0xFF9FC69B) : const Color(0xFFE07878)))),
            ],
            const SizedBox(height: 20),
            const Text('전투 기록', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF17171D),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: log.reversed.take(8).map((line) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text('› $line', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                )).toList(),
              ),
            ),
            const SizedBox(height: 18),
            const Text('프로토타입 · 전투 규칙과 수치는 개발용 예시입니다.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white30, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}
