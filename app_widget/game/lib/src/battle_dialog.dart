import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:app_game_core/app_game_core.dart';

/// Plays an already-resolved report; timers never advance game rules.
class BattleDialog extends StatefulWidget {
  const BattleDialog({super.key, required this.report});

  final BattleReport report;

  @override
  State<BattleDialog> createState() => _BattleDialogState();
}

class _BattleDialogState extends State<BattleDialog> {
  Timer? _timer;
  int _shown = 0;
  bool _fast = false;

  bool get _finished => _shown >= widget.report.rounds.length;

  @override
  void initState() {
    super.initState();
    _play();
  }

  void _play() {
    _timer?.cancel();
    if (_finished) return;
    _timer = Timer.periodic(Duration(milliseconds: _fast ? 160 : 700), (timer) {
      if (!mounted) return;
      setState(() => _shown++);
      if (_finished) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final visible = report.rounds.take(_shown).toList();
    return PopScope(
      canPop: _finished,
      child: AlertDialog(
        title: Text(
          _finished
              ? (report.won ? '胜负已分 · 获胜' : '暂避锋芒')
              : '交锋 · ${report.enemyName}',
        ),
        content: SizedBox(
          width: 560,
          height: 320,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('作战方针：${battleTacticLabel(report.tactic)}'),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: report.rounds.isEmpty
                    ? 1
                    : _shown / report.rounds.length,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  reverse: true,
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final round = visible[visible.length - 1 - index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(round.text),
                    );
                  },
                ),
              ),
              if (_finished)
                Text(
                  report.won ? '余下气血：${report.remainingHp}' : '可以返回村落休整，再寻良机。',
                ),
            ],
          ),
        ),
        actions: [
          if (!_finished) ...[
            TextButton(
              onPressed: () {
                setState(() => _fast = !_fast);
                _play();
              },
              child: Text(_fast ? '正常速度' : '加速'),
            ),
            TextButton(
              onPressed: () {
                _timer?.cancel();
                setState(() => _shown = report.rounds.length);
              },
              child: const Text('查看结果'),
            ),
          ],
          if (_finished)
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('继续行走江湖'),
            ),
        ],
      ),
    );
  }
}
