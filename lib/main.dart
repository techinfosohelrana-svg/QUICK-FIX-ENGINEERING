import 'package:flutter/material.dart';

void main() => runApp(const QuickFixApp());

const Color gold = Color(0xFFB78A35);
const Color ink = Color(0xFF30343A);
const Color paper = Color(0xFFF5F4F0);

const List<String> roles = <String>[
  'Admin',
  'Mechanical Fitter',
  'Supervisor',
  'Assistant Supervisor',
  'Technician',
];

class Job {
  Job({
    required this.id,
    required this.equipment,
    required this.location,
    required this.priority,
    required this.problem,
    required this.created,
  });

  final String id;
  final String equipment;
  final String location;
  final String priority;
  final String problem;
  final String created;

  String technician = '';
  String workDone = '';
  String status = 'Pending';
}

class QuickFixApp extends StatelessWidget {
  const QuickFixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QUICK FIX ENGINEERING',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: paper,
        colorScheme: ColorScheme.fromSeed(seedColor: gold),
      ),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController usernameController =
      TextEditingController();
  final TextEditingController passwordController =
      TextEditingController();

  String selectedRole = 'Technician';

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Icon(
                  Icons.build_circle,
                  size: 76,
                  color: gold,
                ),
                const SizedBox(height: 16),
                const Text(
                  'QUICK FIX',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    color: ink,
                    letterSpacing: 2,
                  ),
                ),
                const Text(
                  'ENGINEERING',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: gold,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 5,
                  ),
                ),
                const SizedBox(height: 30),
                const Text(
                  'Sign in',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: usernameController,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    border: OutlineInputBorder(),
                  ),
                  items: roles
                      .map(
                        (String role) => DropdownMenuItem<String>(
                          value: role,
                          child: Text(role),
                        ),
                      )
                      .toList(),
                  onChanged: (String? value) {
                    if (value != null) {
                      setState(() => selectedRole = value);
                    }
                  },
                ),
                const SizedBox(height: 18),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: ink,
                    padding: const EdgeInsets.all(16),
                  ),
                  onPressed: () {
                    final String name =
                        usernameController.text.trim().isEmpty
                            ? 'Team Member'
                            : usernameController.text.trim();

                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute<void>(
                        builder: (BuildContext context) => HomePage(
                          username: name,
                          role: selectedRole,
                        ),
                      ),
                    );
                  },
                  child: const Text('LOGIN'),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Demo prototype: secure login is not connected yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.username,
    required this.role,
  });

  final String username;
  final String role;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<Job> jobs = <Job>[];
  int selectedTab = 0;

  int get pendingCount =>
      jobs.where((Job job) => job.status != 'Complete').length;

  int get completedCount =>
      jobs.where((Job job) => job.status == 'Complete').length;

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = <Widget>[
      _buildDashboard(),
      _buildJobList(
        'Pending Jobs',
        jobs.where((Job job) => job.status != 'Complete').toList(),
      ),
      _buildJobList(
        'Complete Jobs',
        jobs.where((Job job) => job.status == 'Complete').toList(),
      ),
      _buildJobList('Job History', jobs),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'QUICK FIX ENGINEERING',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        actions: <Widget>[
          PopupMenuButton<String>(
            onSelected: (String value) {
              if (value == 'Logout') {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute<void>(
                    builder: (BuildContext context) =>
                        const LoginPage(),
                  ),
                );
              }
            },
            itemBuilder: (BuildContext context) =>
                const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'Logout',
                child: Text('Logout'),
              ),
            ],
          ),
        ],
      ),
      body: pages[selectedTab],
      floatingActionButton: selectedTab == 0
          ? FloatingActionButton.extended(
              backgroundColor: ink,
              foregroundColor: Colors.white,
              onPressed: _showNewComplaint,
              icon: const Icon(Icons.add),
              label: const Text('NEW COMPLAINT'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTab,
        onDestinationSelected: (int value) {
          setState(() => selectedTab = value);
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.pending_actions),
            label: 'Pending',
          ),
          NavigationDestination(
            icon: Icon(Icons.task_alt),
            label: 'Complete',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'History',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: ink,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: <Widget>[
              const CircleAvatar(
                backgroundColor: gold,
                child: Icon(Icons.engineering, color: ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Welcome, ${widget.username}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.role,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: _statCard(
                'TOTAL JOBS',
                jobs.length,
                Icons.assignment,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'PENDING',
                pendingCount,
                Icons.pending_actions,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _statCard(
                'COMPLETED',
                completedCount,
                Icons.check_circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'RUNNING',
                jobs.where((Job job) => job.status == 'Running').length,
                Icons.autorenew,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const Text(
          'RECENT JOBS',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        if (jobs.isEmpty)
          const Padding(
            padding: EdgeInsets.all(22),
            child: Text(
              'No jobs yet. Tap NEW COMPLAINT to create the first job.',
              textAlign: TextAlign.center,
            ),
          )
        else
          ...jobs.reversed.take(4).map(_jobCard),
      ],
    );
  }

  Widget _statCard(String label, int value, IconData icon) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: gold),
            const SizedBox(height: 8),
            Text(
              '$value',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildJobList(String title, List<Job> list) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Text(
              'No records found.',
              textAlign: TextAlign.center,
            ),
          ),
        ...list.reversed.map(_jobCard),
      ],
    );
  }

  Widget _jobCard(Job job) {
    final Color statusColor = job.status == 'Complete'
        ? Colors.green
        : job.status == 'Running'
            ? gold
            : Colors.red;

    return Card(
      color: Colors.white,
      child: ListTile(
        onTap: () => _showJobDetails(job),
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.15),
          child: Icon(Icons.build_outlined, color: statusColor),
        ),
        title: Text(
          '${job.id} • ${job.equipment}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${job.problem}\n${job.created}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          job.status,
          style: TextStyle(
            color: statusColor,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Future<void> _showNewComplaint() async {
    final TextEditingController equipmentController =
        TextEditingController();
    final TextEditingController locationController =
        TextEditingController();
    final TextEditingController problemController =
        TextEditingController();

    String priority = 'Normal';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                20,
                18,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Text(
                      'NEW COMPLAINT',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: equipmentController,
                      decoration: const InputDecoration(
                        labelText: 'Equipment name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: locationController,
                      decoration: const InputDecoration(
                        labelText: 'Location',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: priority,
                      decoration: const InputDecoration(
                        labelText: 'Priority',
                        border: OutlineInputBorder(),
                      ),
                      items: <String>[
                        'Low',
                        'Normal',
                        'High',
                        'Emergency',
                      ]
                          .map(
                            (String item) => DropdownMenuItem<String>(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: (String? value) {
                        if (value != null) {
                          setSheetState(() => priority = value);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: problemController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Complaint details',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () {
                        if (equipmentController.text.trim().isEmpty ||
                            problemController.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Equipment and complaint details are required.',
                              ),
                            ),
                          );
                          return;
                        }

                        final DateTime now = DateTime.now();

                        final String jobId =
                            'QF-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${(jobs.length + 1).toString().padLeft(3, '0')}';

                        setState(() {
                          jobs.add(
                            Job(
                              id: jobId,
                              equipment: equipmentController.text.trim(),
                              location: locationController.text.trim(),
                              priority: priority,
                              problem: problemController.text.trim(),
                              created: now.toLocal().toString().substring(0, 16),
                            ),
                          );
                        });

                        Navigator.pop(sheetContext);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: ink,
                      ),
                      child: const Text('SUBMIT COMPLAINT'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    equipmentController.dispose();
    locationController.dispose();
    problemController.dispose();
  }

  Future<void> _showJobDetails(Job job) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                20,
                18,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      job.id,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text('${job.equipment} • ${job.location}'),
                    const SizedBox(height: 8),
                    Text('Priority: ${job.priority}'),
                    Text('Status: ${job.status}'),
                    const Divider(height: 24),
                    const Text(
                      'COMPLAINT',
                      style: TextStyle(
                        color: gold,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(job.problem),
                    const SizedBox(height: 8),
                    Text('Created: ${job.created}'),
                    if (job.technician.isNotEmpty)
                      Text('Received by: ${job.technician}'),
                    if (job.workDone.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 8),
                      const Text(
                        'WORK DONE',
                        style: TextStyle(
                          color: gold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(job.workDone),
                    ],
                    const SizedBox(height: 16),
                    if (job.status == 'Pending')
                      FilledButton(
                        onPressed: () {
                          setState(() {
                            job.technician = widget.username;
                            job.status = 'Running';
                          });
                          setSheetState(() {});
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: ink,
                        ),
                        child: const Text('RECEIVE JOB'),
                      ),
                    if (job.status == 'Running' &&
                        job.technician == widget.username)
                      OutlinedButton.icon(
                        onPressed: () => _completeJob(job, setSheetState),
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('COMPLETE JOB'),
                      ),
                    if (job.status == 'Running' &&
                        job.technician != widget.username)
                      const Text(
                        'This job is assigned to another technician.',
                        style: TextStyle(color: Colors.red),
                      ),
                    if (job.status == 'Complete')
                      const Text(
                        'Job completed.',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _completeJob(
    Job job,
    StateSetter setSheetState,
  ) async {
    final TextEditingController workController =
        TextEditingController(text: job.workDone);

    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Complete Job'),
          content: TextField(
            controller: workController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Work done details',
              border: OutlineInputBorder(),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  workController.text.trim(),
                );
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        job.workDone = result;
        job.status = 'Complete';
      });
      setSheetState(() {});
    }

    workController.dispose();
  }
}
