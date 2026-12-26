import 'package:flutter/material.dart';

void main() => runApp(const QuickFixApp());

const gold = Color(0xFFB78A35);
const ink = Color(0xFF30343A);
const paper = Color(0xFFF5F4F0);
const roles = ['Admin', 'Mechanical Fitter', 'Supervisor', 'Assistant Supervisor', 'Technician'];

class Job {
  Job({required this.id, required this.equipment, required this.location,
    required this.priority, required this.problem, required this.created,
    this.technician = '', this.workDone = '', this.status = 'Pending'});
  final String id, equipment, location, priority, problem, created;
  String technician, workDone, status;
}

class QuickFixApp extends StatelessWidget {
  const QuickFixApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'QUICK FIX ENGINEERING',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true, scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(seedColor: gold, surface: paper),
      appBarTheme: const AppBarTheme(backgroundColor: paper, foregroundColor: ink,
        elevation: 0, centerTitle: false),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none),
      ),
    ),
    home: const LoginPage(),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final user = TextEditingController();
  final pass = TextEditingController();
  String role = roles.last;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24), child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(height: 88, width: 88, alignment: Alignment.center,
              decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(24)),
              child: const Icon(Icons.build_circle_outlined, color: gold, size: 52)),
            const SizedBox(height: 22),
            const Text('QUICK FIX', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 2, color: ink)),
            const Text('ENGINEERING', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, letterSpacing: 5, color: gold, fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),
            const Text('Sign in', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            TextField(controller: user, decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.person_outline))),
            const SizedBox(height: 12),
            TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline))),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(value: role, decoration: const InputDecoration(labelText: 'Select role'),
              items: roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
              onChanged: (v) => setState(() => role = v ?? roles.last)),
            const SizedBox(height: 22),
            FilledButton(onPressed: () => Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (_) => HomePage(username: user.text.trim().isEmpty ? 'Team Member' : user.text.trim(), role: role))),
              style: FilledButton.styleFrom(backgroundColor: ink, padding: const EdgeInsets.all(16)),
              child: const Text('LOGIN', style: TextStyle(letterSpacing: 1, fontWeight: FontWeight.bold))),
            const SizedBox(height: 12),
            const Text('Prototype login: backend authentication is not connected yet.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontSize: 11)),
          ],
        ),
      ),
    ))),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.username, required this.role});
  final String username, role;
  @override State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  final List<Job> jobs = [];
  int tab = 0;
  void refresh() => setState(() {});
  int get pending => jobs.where((j) => j.status != 'Complete').length;
  int get complete => jobs.where((j) => j.status == 'Complete').length;
  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboard(), jobList('Pending Jobs', jobs.where((j) => j.status != 'Complete').toList()),
      jobList('Complete Jobs', jobs.where((j) => j.status == 'Complete').toList()),
      jobList('Job History', jobs),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('QUICK FIX ENGINEERING', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: .5)),
        actions: [PopupMenuButton<String>(icon: const Icon(Icons.menu), onSelected: (v) {
          if (v == 'Logout') Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
          if (v == 'Profile') showAboutDialog(context: context, applicationName: widget.username, children: [Text('Role: ${widget.role}')]);
        }, itemBuilder: (_) => const [PopupMenuItem(value: 'Profile', child: Text('Profile')), PopupMenuItem(value: 'Logout', child: Text('Logout'))])]),
      body: pages[tab],
      floatingActionButton: tab == 0 ? FloatingActionButton.extended(
        backgroundColor: ink, foregroundColor: Colors.white, onPressed: newComplaint,
        icon: const Icon(Icons.add), label: const Text('NEW COMPLAINT')) : null,
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.pending_actions), label: 'Pending'),
          NavigationDestination(icon: Icon(Icons.task_alt), label: 'Complete'),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
        ]),
    );
  }

  Widget dashboard() => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        const CircleAvatar(backgroundColor: gold, child: Icon(Icons.engineering, color: ink)),
        const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Welcome, ${widget.username}', style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
          Text(widget.role, style: const TextStyle(color: Colors.white70)),
        ])),
        const Icon(Icons.settings_outlined, color: Colors.white70),
      ])),
    const SizedBox(height: 16),
    Row(children: [
      Expanded(child: statCard('TOTAL JOBS', '${jobs.length}', Icons.assignment, gold)),
      const SizedBox(width: 10), Expanded(child: statCard('PENDING', '$pending', Icons.pending_actions, Colors.red.shade300)),
    ]),
    const SizedBox(height: 10),
    Row(children: [
      Expanded(child: statCard('COMPLETED', '$complete', Icons.check_circle_outline, Colors.green)),
      const SizedBox(width: 10), Expanded(child: statCard('RUNNING', '${jobs.where((j) => j.status == 'Running').length}', Icons.autorenew, gold)),
    ]),
    const SizedBox(height: 18),
    const Text('QUICK ACTIONS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1, color: ink)),
    const SizedBox(height: 10),
    GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.8, children: [
        actionTile('New Complaint', Icons.add_box_outlined, newComplaint),
        actionTile('Work Report', Icons.description_outlined, () => showMessage('Work Report screen will be added in the next stage.')),
        actionTile('Team Members', Icons.groups_outlined, () => showMessage('Team member management will be connected in the next stage.')),
        actionTile('Team Chat', Icons.chat_bubble_outline, () => showMessage('Online team chat requires backend setup.')),
      ]),
    const SizedBox(height: 18),
    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      const Text('RECENT JOBS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
      TextButton(onPressed: () => setState(() => tab = 3), child: const Text('View all')),
    ]),
    if (jobs.isEmpty) const Padding(padding: EdgeInsets.all(18), child: Text('No jobs yet. Tap NEW COMPLAINT to create the first job.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)))
    else ...jobs.reversed.take(3).map(jobTile),
  ]);

  Widget statCard(String title, String value, IconData icon, Color color) => Container(
    padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
    child: Row(children: [Icon(icon, color: color, size: 27), const SizedBox(width: 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: ink)),
        Text(title, style: const TextStyle(fontSize: 10, letterSpacing: .5, color: Colors.black54)),
      ])]),
  );
  Widget actionTile(String title, IconData icon, VoidCallback action) => InkWell(onTap: action,
    borderRadius: BorderRadius.circular(14), child: Container(
      padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [Icon(icon, color: gold, size: 26), const SizedBox(width: 9), Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)))]),
    ));

  Widget jobList(String title, List<Job> list) => ListView(padding: const EdgeInsets.all(16), children: [
    Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
    const SizedBox(height: 12),
    if (list.isEmpty) const Padding(padding: EdgeInsets.all(30), child: Text('No records found.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54))),
    ...list.reversed.map(jobTile),
  ]);

  Widget jobTile(Job job) => Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: ListTile(onTap: () => openJob(job), contentPadding: const EdgeInsets.all(14),
      leading: CircleAvatar(backgroundColor: job.status == 'Complete' ? Colors.green.shade100 : job.status == 'Running' ? const Color(0xFFFFE8B8) : Colors.red.shade100,
        child: Icon(Icons.build_outlined, color: job.status == 'Complete' ? Colors.green : job.status == 'Running' ? gold : Colors.red)),
      title: Text('${job.id} • ${job.equipment}', style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text('${job.problem}\n${job.created} • ${job.technician.isEmpty ? 'Not received' : job.technician}', maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Text(job.status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold,
        color: job.status == 'Complete' ? Colors.green : job.status == 'Running' ? gold : Colors.red)),
    ));

  void newComplaint() {
    final equipment = TextEditingController(), location = TextEditingController(), problem = TextEditingController();
    String priority = 'Normal';
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: paper,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(18, 20, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          const Text('NEW COMPLAINT', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          TextField(controller: equipment, decoration: const InputDecoration(labelText: 'Equipment name')),
          const SizedBox(height: 10), TextField(controller: location, decoration: const InputDecoration(labelText: 'Location')),
          const SizedBox(height: 10), DropdownButtonFormField<String>(value: priority, decoration: const InputDecoration(labelText: 'Priority'),
            items: ['Low', 'Normal', 'High', 'Emergency'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
            onChanged: (v) => setSheet(() => priority = v ?? 'Normal')),
          const SizedBox(height: 10), TextField(controller: problem, maxLines: 4, decoration: const InputDecoration(labelText: 'Complaint details')),
          const SizedBox(height: 16), FilledButton(onPressed: () {
            if (equipment.text.trim().isEmpty || problem.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Equipment and complaint details are required.')));
              return;
            }
            final now = DateTime.now();
            setState(() => jobs.add(Job(id: 'QF-${now.year}${now.month.toString().padLeft(2,'0')}${now.day.toString().padLeft(2,'0')}-${(jobs.length+1).toString().padLeft(3,'0')}',
              equipment: equipment.text.trim(), location: location.text.trim(), priority: priority,
              problem: problem.text.trim(), created: now.toLocal().toString().substring(0,16))));
            Navigator.pop(ctx);
          }, style: FilledButton.styleFrom(backgroundColor: ink, padding: const EdgeInsets.all(15)), child: const Text('SUBMIT COMPLAINT')),
        ])),
      )),
    );
  }

  void openJob(Job job) => showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: paper,
    builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) => Padding(
      padding: EdgeInsets.fromLTRB(18, 20, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
      child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text(job.id, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        Text('${job.equipment} • ${job.location}'),
        const SizedBox(height: 8),
        Text('Priority: ${job.priority}     Status: ${job.status}', style: const TextStyle(fontWeight: FontWeight.bold)),
        const Divider(height: 24),
        const Text('COMPLAINT', style: TextStyle(fontWeight: FontWeight.bold, color: gold)),
        Text(job.problem),
        const SizedBox(height: 8), Text('Created: ${job.created}'),
        if (job.technician.isNotEmpty) Text('Received by: ${job.technician}'),
        if (job.workDone.isNotEmpty) ...[const SizedBox(height: 8), const Text('WORK DONE', style: TextStyle(fontWeight: FontWeight.bold, color: gold)), Text(job.workDone)],
        const SizedBox(height: 18),
        if (job.status == 'Pending') FilledButton(onPressed: () {
          setState(() { job.technician = widget.username; job.status = 'Running'; }); setSheet(() {});
          refresh();
        }, style: FilledButton.styleFrom(backgroundColor: ink), child: const Text('RECEIVE JOB')),
        if (job.status == 'Running' && job.technician == widget.username) OutlinedButton.icon(
          onPressed: () async {
            final c = TextEditingController(text: job.workDone);
            final result = await showDialog<String>(context: context, builder: (d) => AlertDialog(
              title: const Text('Complete Job'), content: TextField(controller: c, maxLines: 4, decoration: const InputDecoration(labelText: 'Work done details')),
              actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
                FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Save'))]));
            if (result != null && result.trim().isNotEmpty) {
              setState(() { job.workDone = result.trim(); job.status = 'Complete'; }); setSheet(() {}); refresh();
            }
          }, icon: const Icon(Icons.check_circle_outline), label: const Text('COMPLETE JOB')),
        ),
        if (job.status == 'Running' && job.technician != widget.username)
          const Text('This job is assigned to another technician.', style: TextStyle(color: Colors.red)),
        if (job.status == 'Complete') OutlinedButton.icon(onPressed: () {
          final text = 'QUICK FIX ENGINEERING\\n${job.id}\\nEquipment: ${job.equipment}\\nProblem: ${job.problem}\\nWork done: ${job.workDone}\\nTechnician: ${job.technician}\\nDate: ${job.created}';
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('Report text prepared. WhatsApp sharing will be connected in the next stage.'), action: SnackBarAction(label: 'COPY', onPressed: () {})));
        }, icon: const Icon(Icons.share), label: const Text('SHARE REPORT')),
      ])),
    )),
  );

  void showMessage(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
