import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Timebox',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Inter'),
      home: const RootScreen(),
    );
  }
}

// ── Data Models ──────────────────────────────────────────────

class TaskItem {
  final int id;
  String text;
  int? priority;

  TaskItem({required this.id, required this.text, this.priority});
}

class TimelineBlock {
  final TaskItem task;
  final int startSlot; // 0 = 06:00, 1 = 06:30, ...
  final int durationSlots; // 1 slot = 30min

  TimelineBlock({
    required this.task,
    required this.startSlot,
    required this.durationSlots,
  });
}

// ── Root Screen ───────────────────────────────────────────────

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int _activeTab = 0;

  static const int maxPriority = 3;
  bool _isAdding = false;
  final TextEditingController _addController = TextEditingController();
  final FocusNode _addFocusNode = FocusNode();

  final List<TaskItem> _tasks = [];
  final List<TimelineBlock> _blocks = [];

  // Settings — shared with S2 & S3
  int _startHour = 6;
  int _endHour = 22;

  @override
  void dispose() {
    _addController.dispose();
    _addFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F2),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _activeTab == 0
                  ? S1TasksTab(
                      tasks: _tasks,
                      blocks: _blocks,
                      maxPriority: maxPriority,
                      isAdding: _isAdding,
                      addController: _addController,
                      addFocusNode: _addFocusNode,
                      onIsAddingChanged: (v) => setState(() => _isAdding = v),
                      onTasksChanged: () => setState(() {}),
                    )
                  : _activeTab == 1
                      ? S2TimelineTab(
                          tasks: _tasks,
                          blocks: _blocks,
                          startHour: _startHour,
                          endHour: _endHour,
                          onBlocksChanged: () => setState(() {}),
                        )
                      : S3SettingsTab(
                          startHour: _startHour,
                          endHour: _endHour,
                          onChanged: (s, e) => setState(() {
                            _startHour = s;
                            _endHour = e;
                          }),
                        ),
            ),
            _buildTabBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    final tabs = [
      {'icon': '📋', 'label': 'Tasks'},
      {'icon': '⏱', 'label': 'Timeline'},
      {'icon': '⚙️', 'label': 'Settings'},
    ];

    return Container(
      height: 83,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE0D9CC))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(tabs.length, (i) {
          final isActive = _activeTab == i;
          return GestureDetector(
            onTap: () => setState(() => _activeTab = i),
            child: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Text(
                '${tabs[i]['icon']} ${tabs[i]['label']}',
                style: TextStyle(
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 11,
                  color: isActive ? const Color(0xFFFA9E14) : const Color(0xFFA69E91),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// S1 — Tasks Tab
// ════════════════════════════════════════════════════════════

class S1TasksTab extends StatefulWidget {
  final List<TaskItem> tasks;
  final List<TimelineBlock> blocks;
  final int maxPriority;
  final bool isAdding;
  final TextEditingController addController;
  final FocusNode addFocusNode;
  final ValueChanged<bool> onIsAddingChanged;
  final VoidCallback onTasksChanged;

  const S1TasksTab({
    super.key,
    required this.tasks,
    required this.blocks,
    required this.maxPriority,
    required this.isAdding,
    required this.addController,
    required this.addFocusNode,
    required this.onIsAddingChanged,
    required this.onTasksChanged,
  });

  @override
  State<S1TasksTab> createState() => _S1TasksTabState();
}

class _S1TasksTabState extends State<S1TasksTab> {
  // 편집 중인 task id (-1 = 없음)
  int _editingId = -1;
  final TextEditingController _editController = TextEditingController();
  final FocusNode _editFocusNode = FocusNode();

  @override
  void dispose() {
    _editController.dispose();
    _editFocusNode.dispose();
    super.dispose();
  }

  int get _priorityCount =>
      widget.tasks.where((t) => t.priority != null).length;

  List<TaskItem> get _priorityTasks =>
      widget.tasks.where((t) => t.priority != null).toList()
        ..sort((a, b) => a.priority!.compareTo(b.priority!));

  List<TaskItem> get _normalTasks =>
      widget.tasks.where((t) => t.priority == null).toList();

  void _togglePriority(TaskItem task) {
    setState(() {
      if (task.priority != null) {
        final removed = task.priority!;
        task.priority = null;
        for (final t in widget.tasks) {
          if (t.priority != null && t.priority! > removed) {
            t.priority = t.priority! - 1;
          }
        }
      } else {
        if (_priorityCount >= widget.maxPriority) return;
        task.priority = _priorityCount + 1;
      }
    });
    widget.onTasksChanged();
  }

  void _deleteTask(TaskItem task) {
    setState(() {
      if (task.priority != null) {
        final removed = task.priority!;
        widget.tasks.remove(task);
        for (final t in widget.tasks) {
          if (t.priority != null && t.priority! > removed) {
            t.priority = t.priority! - 1;
          }
        }
      } else {
        widget.tasks.remove(task);
      }
      // Timeline 블록에서도 동일 task id 제거
      widget.blocks.removeWhere((b) => b.task.id == task.id);
    });
    widget.onTasksChanged();
  }

  void _startEdit(TaskItem task) {
    setState(() {
      _editingId = task.id;
      _editController.text = task.text;
    });
    Future.delayed(const Duration(milliseconds: 50), () {
      _editFocusNode.requestFocus();
    });
  }

  void _submitEdit(TaskItem task) {
    final text = _editController.text.trim();
    if (text.isNotEmpty) {
      setState(() {
        task.text = text;
        _editingId = -1;
      });
      widget.onTasksChanged();
    }
  }

  void _addTask() {
    final text = widget.addController.text.trim();
    if (text.isNotEmpty) {
      setState(() {
        widget.tasks.add(
          TaskItem(id: DateTime.now().millisecondsSinceEpoch, text: text),
        );
      });
    }
    widget.addController.clear();
    widget.onIsAddingChanged(false);
    widget.onTasksChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Column(
              children: [
                _buildPriorityBanner(),
                const SizedBox(height: 12),
                ..._priorityTasks.map((t) => _editingId == t.id
                      ? _buildEditInput(t)
                      : _SwipeableTaskCard(
                          key: ValueKey(t.id),
                          height: 72,
                          onTap: () => _togglePriority(t),
                          onDelete: () => _deleteTask(t),
                          onEdit: () => _startEdit(t),
                          child: _buildPriorityTaskContent(t),
                          cardColor: const Color(0xFFFFF7E5),
                          borderColor: const Color(0xFFFAB840),
                        )),
                ..._normalTasks.map((t) => _editingId == t.id
                      ? _buildEditInput(t)
                      : _SwipeableTaskCard(
                          key: ValueKey(t.id),
                          height: 64,
                          onTap: _priorityCount < widget.maxPriority
                              ? () => _togglePriority(t)
                              : null,
                          onDelete: () => _deleteTask(t),
                          onEdit: () => _startEdit(t),
                          opacity: _priorityCount < widget.maxPriority ? 1.0 : 0.6,
                          child: _buildNormalTaskContent(t),
                          cardColor: Colors.white,
                          borderColor: const Color(0xFFE0D9CC),
                        )),
                widget.isAdding ? _buildAddInput() : _buildAddButton(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      height: 88,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            'My Tasks',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 28,
              color: Color(0xFF141414),
              height: 1.21,
            ),
          ),
          SizedBox(height: 8),
          Text(
            '탭하여 우선순위 설정 · 최대 3개',
            style: TextStyle(
              fontWeight: FontWeight.w400,
              fontSize: 13,
              color: Color(0xFF999185),
              height: 1.21,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriorityBanner() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5E0),
        border: Border.all(color: const Color(0xFFFAC259)),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        '⭐  오늘의 TOP 3 우선순위  —  $_priorityCount / ${widget.maxPriority} 선택됨',
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: Color(0xFFBD700A),
          height: 1.21,
        ),
      ),
    );
  }

  Widget _buildPriorityTaskContent(TaskItem task) {
    return Row(
      children: [
        Container(
          width: 4,
          decoration: const BoxDecoration(
            color: Color(0xFFFAB840),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(7),
              bottomLeft: Radius.circular(7),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.text,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: Color(0xFF141414),
                    height: 1.21,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '⭐ 우선순위 ${task.priority}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                    color: Color(0xFFBD700A),
                    height: 1.21,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNormalTaskContent(TaskItem task) {
    return Row(
      children: [
        Container(
          width: 4,
          decoration: const BoxDecoration(
            color: Color(0xFFE0D9CC),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(7),
              bottomLeft: Radius.circular(7),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              task.text,
              style: const TextStyle(
                fontWeight: FontWeight.w400,
                fontSize: 15,
                color: Color(0xFF333333),
                height: 1.21,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditInput(TaskItem task) {
    return Container(
      height: 52,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFFAB840), width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _editController,
              focusNode: _editFocusNode,
              style: const TextStyle(fontSize: 15, color: Color(0xFF141414)),
              decoration: const InputDecoration(
                border: InputBorder.none,
              ),
              onSubmitted: (_) => _submitEdit(task),
              onEditingComplete: () => _submitEdit(task),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _submitEdit(task),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFAB840),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                '저장',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: () {
        widget.onIsAddingChanged(true);
        Future.delayed(const Duration(milliseconds: 50), () {
          widget.addFocusNode.requestFocus();
        });
      },
      child: Container(
        height: 52,
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF0EBE0),
          border: Border.all(color: const Color(0xFFC7BFB2)),
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: const Text(
          '＋  할 일 추가하기',
          style: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 15,
            color: Color(0xFF80786E),
          ),
        ),
      ),
    );
  }

  Widget _buildAddInput() {
    return Container(
      height: 52,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFFAB840), width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: widget.addController,
              focusNode: widget.addFocusNode,
              style: const TextStyle(fontSize: 15, color: Color(0xFF141414)),
              decoration: const InputDecoration(
                hintText: '새 할 일 입력...',
                hintStyle: TextStyle(color: Color(0xFF999185)),
                border: InputBorder.none,
              ),
              onSubmitted: (_) => _addTask(),
              onEditingComplete: _addTask,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _addTask,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFAB840),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                '추가',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// Swipeable Task Card
// ════════════════════════════════════════════════════════════

class _SwipeableTaskCard extends StatefulWidget {
  final Widget child;
  final double height;
  final Color cardColor;
  final Color borderColor;
  final VoidCallback? onTap;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final double opacity;

  const _SwipeableTaskCard({
    super.key,
    required this.child,
    required this.height,
    required this.cardColor,
    required this.borderColor,
    required this.onDelete,
    required this.onEdit,
    this.onTap,
    this.opacity = 1.0,
  });

  @override
  State<_SwipeableTaskCard> createState() => _SwipeableTaskCardState();
}

class _SwipeableTaskCardState extends State<_SwipeableTaskCard>
    with SingleTickerProviderStateMixin {
  // 연필 + 휴지통 두 버튼
  static const double _btnWidth = 64.0;
  static const double _totalActionWidth = _btnWidth * 2 + 4;

  late final AnimationController _controller;
  late final Animation<double> _offsetAnim;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _offsetAnim =
        Tween<double>(begin: 0, end: -_totalActionWidth).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_isOpen) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
    _isOpen = !_isOpen;
  }

  void _close() {
    if (_isOpen) {
      _controller.reverse();
      _isOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        if (details.delta.dx < -2 && !_isOpen) _toggle();
        if (details.delta.dx > 2 && _isOpen) _toggle();
      },
      onTap: _isOpen ? _close : widget.onTap,
      child: Container(
        height: widget.height,
        margin: const EdgeInsets.only(bottom: 8),
        child: Stack(
          children: [
            // 뒤쪽: 연필(노란색) + 휴지통(빨간색)
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: _totalActionWidth,
                  height: widget.height,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 연필 버튼
                      GestureDetector(
                        onTap: () {
                          _close();
                          widget.onEdit();
                        },
                        child: Container(
                          width: _btnWidth,
                          height: widget.height,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAB840),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.edit_outlined,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                      // 휴지통 버튼
                      GestureDetector(
                        onTap: widget.onDelete,
                        child: Container(
                          width: _btnWidth,
                          height: widget.height,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4242),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // 앞쪽: 카드 (슬라이드)
            AnimatedBuilder(
              animation: _offsetAnim,
              builder: (context, child) => Transform.translate(
                offset: Offset(_offsetAnim.value, 0),
                child: child,
              ),
              child: Opacity(
                opacity: widget.opacity,
                child: Container(
                  height: widget.height,
                  decoration: BoxDecoration(
                    color: widget.cardColor,
                    border: Border.all(color: widget.borderColor),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: widget.child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// S2 — Timeline Tab
// ════════════════════════════════════════════════════════════

class S2TimelineTab extends StatefulWidget {
  final List<TaskItem> tasks;
  final List<TimelineBlock> blocks;
  final int startHour;
  final int endHour;
  final VoidCallback onBlocksChanged;

  const S2TimelineTab({
    super.key,
    required this.tasks,
    required this.blocks,
    required this.startHour,
    required this.endHour,
    required this.onBlocksChanged,
  });

  @override
  State<S2TimelineTab> createState() => _S2TimelineTabState();
}

class _S2TimelineTabState extends State<S2TimelineTab> {
  static const double _slotHeight = 68.0;

  int get _startHour => widget.startHour;
  int get _endHour => widget.endHour;
  // 종료 시간 표시 포함: ex) 6→21 = (21-6)*2 + 1 = 31슬롯 (6:00~21:00)
  int get _totalSlots {
    final hours = _endHour > _startHour
        ? _endHour - _startHour
        : 24 - _startHour + _endHour;
    return hours * 2 + 1;
  }

  List<TimelineBlock> get _blocks => widget.blocks;

  String _slotLabel(int slot) {
    final hour = (_startHour + slot ~/ 2) % 24;
    final minute = (slot % 2) * 30;
    return minute == 0 ? '${hour.toString().padLeft(2, '0')}:00' : ':30';
  }

  bool _isHourSlot(int slot) => slot % 2 == 0;

  TimelineBlock? _blockAt(int slot) {
    for (final b in _blocks) {
      if (b.startSlot == slot) return b;
    }
    return null;
  }

  bool _isCoveredByBlock(int slot) {
    for (final b in _blocks) {
      if (slot > b.startSlot && slot < b.startSlot + b.durationSlots) return true;
    }
    return false;
  }

  void _showTaskPicker(int slot) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _TaskPickerSheet(
        slotLabel: _slotLabel(slot),
        tasks: widget.tasks,
        onSelect: (task) {
          widget.blocks.add(TimelineBlock(
            task: TaskItem(
              id: task.id,
              text: task.text,
              priority: task.priority,
            ),
            startSlot: slot,
            durationSlots: 1,
          ));
          widget.onBlocksChanged();
          Navigator.pop(ctx);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        Expanded(child: _buildTimelineScroll()),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      height: 88,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            'Timeline',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 28,
              color: Color(0xFF141414),
              height: 1.21,
            ),
          ),
          SizedBox(height: 8),
          Text(
            '06:00 — 22:00  ·  슬롯을 탭해서 할 일 배치',
            style: TextStyle(
              fontWeight: FontWeight.w400,
              fontSize: 13,
              color: Color(0xFF999185),
              height: 1.21,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineScroll() {
    final rows = <Widget>[];
    int slot = 0;
    while (slot < _totalSlots) {
      if (_isCoveredByBlock(slot)) {
        slot++;
        continue;
      }
      final block = _blockAt(slot);
      if (block != null) {
        rows.add(_buildSlotRow(slot, block: block));
        slot += block.durationSlots;
      } else {
        rows.add(_buildSlotRow(slot));
        slot++;
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(children: rows),
    );
  }

  Widget _buildSlotRow(int slot, {TimelineBlock? block}) {
    final isHour = _isHourSlot(slot);
    final isLastSlot = slot == _totalSlots - 1;
    final double blockHeight =
        block != null ? block.durationSlots * _slotHeight : _slotHeight;

    // 마지막 슬롯: 종료 시간 레이블만 표시
    if (isLastSlot) {
      return SizedBox(
        height: 14,
        child: Row(
          children: [
            SizedBox(
              width: 60,
              child: Transform.translate(
                offset: const Offset(0, -7),
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    _slotLabel(slot),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: Color(0xFF454038),
                      height: 1.21,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: blockHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 60,
            child: Transform.translate(
              offset: const Offset(0, -7),
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  _slotLabel(slot),
                  style: TextStyle(
                    fontWeight: isHour ? FontWeight.w700 : FontWeight.w400,
                    fontSize: isHour ? 12 : 11,
                    color: isHour ? const Color(0xFF454038) : const Color(0xFFA69E91),
                    height: 1.21,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: block != null
                  ? _buildTaskBlock(block, blockHeight)
                  : _buildEmptySlot(slot, isHour),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySlot(int slot, bool isHour) {
    final borderColor =
        isHour ? const Color(0xFFDED6C9) : const Color(0xFFE5E0D6);

    return GestureDetector(
      onTap: slot < _totalSlots - 1 ? () => _showTaskPicker(slot) : null,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF5F2ED),
          border: Border.all(color: borderColor),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: const Text(
          '+ 탭하여 할 일 추가',
          style: TextStyle(
            fontWeight: FontWeight.w400,
            fontSize: 12,
            color: Color(0xFFC7BFB2),
          ),
        ),
      ),
    );
  }

  Widget _buildTaskBlock(TimelineBlock block, double height) {
    final task = block.task;
    final isPriority1 = task.priority == 1;
    final isPriority2 = task.priority == 2;

    final Color bgColor;
    final Color borderColor;
    final Color barColor;
    final Color timeColor;

    if (isPriority1) {
      bgColor = const Color(0xFFFFF2D1);
      borderColor = const Color(0xFFFAB840);
      barColor = const Color(0xFFFAB840);
      timeColor = const Color(0xFFBD700A);
    } else if (isPriority2) {
      bgColor = const Color(0xFFEBFAED);
      borderColor = const Color(0xFF42A147);
      barColor = const Color(0xFF42A147);
      timeColor = const Color(0xFF2E7D33);
    } else {
      bgColor = const Color(0xFFF5F2ED);
      borderColor = const Color(0xFFDED6C9);
      barColor = const Color(0xFFDED6C9);
      timeColor = const Color(0xFF999185);
    }

    final startLabel = _slotLabel(block.startSlot);
    final endSlot = block.startSlot + block.durationSlots;
    final endHour = (_startHour + endSlot ~/ 2) % 24;
    final endMin = (endSlot % 2) * 30;
    final endLabel =
        '${endHour.toString().padLeft(2, '0')}:${endMin.toString().padLeft(2, '0')}';
    final timeRange = '$startLabel — $endLabel';

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: bgColor,
        border: Border.all(color: borderColor),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(width: 5, color: barColor),
          ),
          if (block.durationSlots >= 2)
            Positioned(
              left: 5,
              right: 0,
              top: _slotHeight,
              child: Container(height: 1, color: const Color(0xFFD9D9D9)),
            ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
              child: LayoutBuilder(
                builder: (context, constraints) => SizedBox(
                  height: constraints.maxHeight,
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          task.text,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: Color(0xFF141414),
                            height: 1.21,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isPriority2
                              ? '$timeRange  ·  ⭐ 우선순위 ${task.priority}'
                              : timeRange,
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                            color: timeColor,
                            height: 1.21,
                          ),
                        ),
                        if (isPriority1) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFA9E14),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              '⭐ 우선순위 1',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                                color: Colors.white,
                                height: 1.21,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// Task Picker Bottom Sheet
// ════════════════════════════════════════════════════════════

class _TaskPickerSheet extends StatelessWidget {
  final String slotLabel;
  final List<TaskItem> tasks;
  final ValueChanged<TaskItem> onSelect;

  const _TaskPickerSheet({
    required this.slotLabel,
    required this.tasks,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 드래그 핸들
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD9D9D9),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // 제목
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$slotLabel 에 배치할 할 일 선택',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: Color(0xFF141414),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '중복 선택 가능',
                    style: TextStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: 12,
                      color: Color(0xFF999185),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFE0D9CC)),
            const SizedBox(height: 8),
            // 할 일 목록
            if (tasks.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Tasks 탭에서 할 일을 먼저 추가해주세요.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF999185),
                  ),
                ),
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: tasks.map((task) => _buildTaskRow(task)).toList(),
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskRow(TaskItem task) {
    final hasPriority = task.priority != null;

    return GestureDetector(
      onTap: () => onSelect(task),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        child: Row(
          children: [
            // 우선순위 색상 도트
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasPriority ? const Color(0xFFFAB840) : const Color(0xFFD9D9D9),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.text,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                      color: Color(0xFF141414),
                    ),
                  ),
                  if (hasPriority) ...[
                    const SizedBox(height: 2),
                    Text(
                      '⭐ 우선순위 ${task.priority}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w400,
                        fontSize: 12,
                        color: Color(0xFFBD700A),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.add, size: 18, color: Color(0xFFA69E91)),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// S3 — Settings Tab
// ════════════════════════════════════════════════════════════

class S3SettingsTab extends StatefulWidget {
  final int startHour;
  final int endHour;
  final void Function(int start, int end) onChanged;

  const S3SettingsTab({
    super.key,
    required this.startHour,
    required this.endHour,
    required this.onChanged,
  });

  @override
  State<S3SettingsTab> createState() => _S3SettingsTabState();
}

class _S3SettingsTabState extends State<S3SettingsTab> {

  String _fmt(int hour) => '${hour.toString().padLeft(2, '0')}:00';

  Future<void> _pickHour(BuildContext context, bool isStart) async {
    final current = isStart ? widget.startHour : widget.endHour;
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _HourPickerSheet(current: current),
    );
    if (picked == null) return;
    final newStart = isStart ? picked : widget.startHour;
    final newEnd = isStart ? widget.endHour : picked;
    widget.onChanged(newStart, newEnd);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Settings',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 28,
                    color: Color(0xFF141414),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  '나의 하루 시간대와 앱 환경을 설정하세요',
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: 13,
                    color: Color(0xFF999185),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 활동 시간대
                const Text(
                  '활동 시간대',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: Color(0xFF999185)),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFE0D9CC)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('🌅  하루 시작', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Color(0xFF403B33))),
                            GestureDetector(
                              onTap: () => _pickHour(context, true),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFAF7F2),
                                  border: Border.all(color: const Color(0xFFFA9E14)),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(_fmt(widget.startHour), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: Color(0xFFFA9E14))),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: Color(0xFFD9D9D9), indent: 20, endIndent: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('🌙  하루 종료', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Color(0xFF403B33))),
                            GestureDetector(
                              onTap: () => _pickHour(context, false),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFAF7F2),
                                  border: Border.all(color: const Color(0xFFFA9E14)),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(_fmt(widget.endHour), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: Color(0xFFFA9E14))),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // 설정 저장 버튼
                GestureDetector(
                  onTap: () {
                    widget.onChanged(widget.startHour, widget.endHour);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('설정이 저장되었습니다.')),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      color: const Color(0xFF141414),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '설정 저장',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: Colors.white),
                    ),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// Hour Picker Bottom Sheet
// ════════════════════════════════════════════════════════════

class _HourPickerSheet extends StatefulWidget {
  final int current;

  const _HourPickerSheet({required this.current});

  @override
  State<_HourPickerSheet> createState() => _HourPickerSheetState();
}

class _HourPickerSheetState extends State<_HourPickerSheet> {
  late int _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.current;
  }

  @override
  Widget build(BuildContext context) {
    // 0~24 (25개: 00:00~24:00)
    final hours = List.generate(25, (i) => i);

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFAF7F2),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 핸들
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD9D9D9),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '시간 선택',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Color(0xFF141414)),
          ),
          const SizedBox(height: 12),

          // 시간 그리드
          SizedBox(
            height: 210,
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.6,
              ),
              itemCount: hours.length,
              itemBuilder: (context, i) {
                final h = hours[i];
                final isSelected = h == _selected;
                return GestureDetector(
                  onTap: () => setState(() => _selected = h),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFFA9E14) : Colors.white,
                      border: Border.all(
                        color: isSelected ? const Color(0xFFFA9E14) : const Color(0xFFE0D9CC),
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${h.toString().padLeft(2, '0')}:00',
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 14,
                        color: isSelected ? Colors.white : const Color(0xFF403B33),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // 확인 버튼
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: GestureDetector(
              onTap: () => Navigator.pop(context, _selected),
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFF141414),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '확인',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
