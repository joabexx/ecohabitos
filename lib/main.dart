import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const EcoHabitosApp());

class EcoHabitosApp extends StatelessWidget {
  const EcoHabitosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'EcoHábitos',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF286A47)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F8F2),
      ),
      home: const HabitsPage(),
    );
  }
}

class Habit {
  final String title;
  final bool done;
  const Habit(this.title, {this.done = false});

  Habit toggle() => Habit(title, done: !done);
  Map<String, dynamic> toJson() => {'title': title, 'done': done};
  factory Habit.fromJson(Map<String, dynamic> json) =>
      Habit(json['title'] as String, done: json['done'] as bool);
}

class HabitStorage {
  static const key = 'eco_habitos_v1';

  // Revise este comentário com a dupla: na abertura, buscamos a lista
  // no armazenamento local e reconstruímos os objetos a partir do JSON.
  Future<List<Habit>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((item) => Habit.fromJson(
      Map<String, dynamic>.from(item as Map),
    )).toList();
  }

  // Revise este comentário com a dupla: a lista inteira é convertida
  // em texto JSON e gravada na mesma chave sempre que sofre uma alteração.
  Future<void> save(List<Habit> habits) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(habits.map((habit) => habit.toJson()).toList());
    final saved = await prefs.setString(key, raw);
    if (!saved) throw StateError('Não foi possível salvar.');
  }
}

class HabitsPage extends StatefulWidget {
  const HabitsPage({super.key});
  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  final storage = HabitStorage();
  List<Habit> habits = [];
  bool loading = true;
  bool saving = false;
  bool loadError = false;
  int get done => habits.where((habit) => habit.done).length;

  @override
  void initState() {
    super.initState();
    loadHabits();
  }

  Future<void> loadHabits() async {
    setState(() { loading = true; loadError = false; });
    try {
      final result = await storage.load();
      if (!mounted) return;
      setState(() { habits = result; loading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() { loading = false; loadError = true; });
    }
  }

  Future<void> commit(List<Habit> next) async {
    if (saving || loading || loadError) return;
    setState(() => saving = true);
    try {
      await storage.save(next);
      if (!mounted) return;
      setState(() => habits = next);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível salvar. Tente novamente.')),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> addHabit() async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => const AddHabitDialog(),
    );
    if (!mounted || title == null) return;
    await commit([...habits, Habit(title)]);
  }

  Future<void> removeHabit(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover hábito?'),
        content: Text('Deseja excluir “${habits[index].title}”?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remover')),
        ],
      ),
    );
    if (!mounted || confirm != true) return;
    final next = [...habits]..removeAt(index);
    await commit(next);
  }

  void openProgress() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ProgressPage(total: habits.length, done: done),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ready = !loading && !saving && !loadError;
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [Icon(Icons.eco_rounded), SizedBox(width: 8), Text('EcoHábitos')]),
        actions: [IconButton(tooltip: 'Meu progresso', onPressed: ready ? openProgress : null, icon: const Icon(Icons.insights_rounded))],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: ready ? addHabit : null,
        icon: const Icon(Icons.add), label: const Text('Novo hábito'),
      ),
      body: SafeArea(
        child: loading ? const Center(child: CircularProgressIndicator())
          : loadError ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Não foi possível carregar os hábitos.'),
              TextButton(onPressed: loadHabits, child: const Text('Tentar novamente')),
            ]))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: colors.primary, borderRadius: BorderRadius.circular(24)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Pequenas ações, grandes mudanças', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: colors.onPrimary, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text('$done de ${habits.length} hábitos concluídos', style: TextStyle(color: colors.onPrimary)),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: habits.isEmpty ? 0 : done / habits.length, color: colors.onPrimary, backgroundColor: colors.onPrimary.withAlpha(65), borderRadius: BorderRadius.circular(10)),
                    const SizedBox(height: 12),
                    TextButton.icon(onPressed: ready ? openProgress : null, style: TextButton.styleFrom(foregroundColor: colors.onPrimary), icon: const Icon(Icons.arrow_forward), label: const Text('Ver meu progresso')),
                  ]),
                ),
                const SizedBox(height: 24),
                Text('Meus hábitos', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('Registre ações e marque as que realizou.'),
                const SizedBox(height: 12),
                if (saving) const LinearProgressIndicator(),
                if (habits.isEmpty)
                  const Card(child: Padding(padding: EdgeInsets.all(26), child: Column(children: [
                    Icon(Icons.spa_outlined, size: 44), SizedBox(height: 12),
                    Text('Nenhum hábito cadastrado', style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 8), Text('Comece adicionando uma ação sustentável.', textAlign: TextAlign.center),
                  ]))),
                for (int i = 0; i < habits.length; i++)
                  Card(
                    child: ListTile(
                      leading: Checkbox(
                        value: habits[i].done,
                        onChanged: ready ? (_) { final next = [...habits]; next[i] = next[i].toggle(); commit(next); } : null,
                      ),
                      title: Text(habits[i].title, style: TextStyle(decoration: habits[i].done ? TextDecoration.lineThrough : null)),
                      subtitle: Text(habits[i].done ? 'Concluído' : 'Pendente'),
                      trailing: IconButton(tooltip: 'Excluir hábito', onPressed: ready ? () => removeHabit(i) : null, icon: const Icon(Icons.delete_outline)),
                    ),
                  ),
              ],
            ),
      ),
    );
  }
}

class AddHabitDialog extends StatefulWidget {
  const AddHabitDialog({super.key});
  @override
  State<AddHabitDialog> createState() => _AddHabitDialogState();
}

class _AddHabitDialogState extends State<AddHabitDialog> {
  final controller = TextEditingController();
  final formKey = GlobalKey<FormState>();
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  void submit() {
    if (formKey.currentState!.validate()) Navigator.pop(context, controller.text.trim());
  }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Novo hábito sustentável'),
    content: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextFormField(controller: controller, autofocus: true, maxLength: 80,
        decoration: const InputDecoration(labelText: 'Nome do hábito', hintText: 'Ex.: Separar o lixo', border: OutlineInputBorder()),
        validator: (text) => text == null || text.trim().isEmpty ? 'Informe um hábito.' : null,
        onFieldSubmitted: (_) => submit(),
      ),
      const Text('Sugestões:'),
      Wrap(spacing: 6, children: [for (final title in ['Economizar água', 'Separar recicláveis', 'Usar garrafa reutilizável']) ActionChip(label: Text(title), onPressed: () => controller.text = title)]),
    ]))),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')), FilledButton(onPressed: submit, child: const Text('Adicionar'))],
  );
}

class ProgressPage extends StatelessWidget {
  final int total;
  final int done;
  const ProgressPage({super.key, required this.total, required this.done});
  static const goal = 5;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final percent = total == 0 ? 0 : (100 * done / total).round();
    final goalProgress = (done / goal).clamp(0.0, 1.0).toDouble();
    return Scaffold(
      appBar: AppBar(title: const Text('Meu progresso')),
      body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
        Card(color: colors.primaryContainer, child: Padding(padding: const EdgeInsets.all(22), child: Column(children: [
          const Icon(Icons.emoji_events_outlined, size: 48),
          const SizedBox(height: 12),
          Text('$percent%', style: Theme.of(context).textTheme.displayMedium?.copyWith(fontWeight: FontWeight.bold)),
          Text('$done de $total hábitos concluídos'),
          const SizedBox(height: 14),
          LinearProgressIndicator(value: total == 0 ? 0 : done / total),
        ]))),
        const SizedBox(height: 16),
        Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Meta ecológica', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('Conclua 5 hábitos da sua lista.'),
          const SizedBox(height: 12),
          LinearProgressIndicator(value: goalProgress),
          const SizedBox(height: 10),
          Text(done >= goal ? 'Parabéns! Meta atingida!' : 'Faltam ${goal - done} hábitos para a meta.'),
        ]))),
        const SizedBox(height: 16),
        const Card(child: Padding(padding: EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Icon(Icons.lightbulb_outline), SizedBox(width: 8), Text('Dica sustentável', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))]),
          SizedBox(height: 12),
          Text('Leve uma garrafa reutilizável para evitar copos descartáveis durante o dia.'),
          SizedBox(height: 10),
          Text('ODS 12 — Consumo e produção responsáveis', style: TextStyle(fontWeight: FontWeight.w600)),
        ]))),
        const SizedBox(height: 12),
        const Text('O painel conta os hábitos que estão concluídos na lista atual; não estima emissões ou recursos economizados.'),
      ])),
    );
  }
}
