
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QuickFixApp());
}

const Color gold = Color(0xFFB78A35);
const Color ink = Color(0xFF30343A);
const Color paper = Color(0xFFF5F4F0);

const List<String> roles = [
  'Admin',
  'Mechanical Fitter',
  'Supervisor',
  'Assistant Supervisor',
  'Technician',
];

class QuickFixApp extends StatelessWidget {
  const QuickFixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'QUICK FIX ENGINEERING',
      theme: ThemeData(
        scaffoldBackgroundColor: paper,
        colorScheme: ColorScheme.fromSeed(seedColor: gold),
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}

class Job {
  String id;
  String equipment;
  String location;
  String priority;
  String problem;
  String created;
  String technician;
  String workDone;
  String status;
  List<String> beforePhotos;
  List<String> afterPhotos;

  Job({
    required this.id,
    required this.equipment,
    required this.location,
    required this.priority,
    required this.problem,
    required this.created,
    this.technician = '',
    this.workDone = '',
    this.status = 'Pending',
    this.beforePhotos = const [],
    this.afterPhotos = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'equipment': equipment,
        'location': location,
        'priority': priority,
        'problem': problem,
        'created': created,
        'technician': technician,
        'workDone': workDone,
        'status': status,
        'beforePhotos': beforePhotos,
        'afterPhotos': afterPhotos,
      };

  factory Job.fromJson(Map<String, dynamic> json) {
    return Job(
      id: json['id'] ?? '',
      equipment: json['equipment'] ?? '',
      location: json['location'] ?? '',
      priority: json['priority'] ?? 'Normal',
      problem: json['problem'] ?? '',
      created: json['created'] ?? '',
      technician: json['technician'] ?? '',
      workDone: json['workDone'] ?? '',
      status: json['status'] ?? 'Pending',
      beforePhotos: List<String>.from(
        json['beforePhotos'] ?? [],
      ),
      afterPhotos: List<String>.from(
        json['afterPhotos'] ?? [],
      ),
    );
  }
}

class LocalStorage {
  static const String jobsKey = 'quick_fix_jobs';

  static Future<void> saveJobs(List<Job> jobs) async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode(
      jobs.map((job) => job.toJson()).toList(),
    );
    await prefs.setString(jobsKey, data);
  }

  static Future<List<Job>> loadJobs() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(jobsKey);

    if (data == null) return [];

    try {
      final decoded = jsonDecode(data) as List;
      return decoded
          .map((item) => Job.fromJson(
                Map<String, dynamic>.from(item),
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<String> savePhoto(XFile photo) async {
    final directory = await getApplicationDocumentsDirectory();
    final photoDirectory = Directory(
      '${directory.path}/quick_fix_photos',
    );

    if (!await photoDirectory.exists()) {
      await photoDirectory.create(recursive: true);
    }

    final filename =
        '${DateTime.now().microsecondsSinceEpoch}_${photo.name}';

    final savedFile = await File(photo.path).copy(
      '${photoDirectory.path}/$filename',
    );

    return savedFile.path;
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final username = TextEditingController();
  final password = TextEditingController();

  String role = 'Technician';

  void login() {
    if (username.text.trim().isEmpty ||
        password.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Username ও Password দিন'),
        ),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => HomePage(
          username: username.text.trim(),
          role: role,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Image.asset(
                'assets/quick_fix_logo.png',
                height: 145,
                errorBuilder: (_, __, ___) =>
                    const Icon(
                  Icons.build_circle,
                  size: 100,
                  color: gold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'QUICK FIX ENGINEERING',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: ink,
                ),
              ),
              const SizedBox(height: 25),
              TextField(
                controller: username,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: role,
                decoration: const InputDecoration(
                  labelText: 'Select Role',
                  border: OutlineInputBorder(),
                ),
                items: roles.map((item) {
                  return DropdownMenuItem(
                    value: item,
                    child: Text(item),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => role = value);
                  }
                },
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: gold,
                    padding: const EdgeInsets.all(16),
                  ),
                  onPressed: login,
                  child: const Text('LOGIN'),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Local Demo Login',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  final String username;
  final String role;

  const HomePage({
    super.key,
    required this.username,
    required this.role,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Job> jobs = [];
  bool loading = true;
  int page = 0;

  final ImagePicker picker = ImagePicker();

  int get pending =>
      jobs.where((j) => j.status == 'Pending').length;

  int get running =>
      jobs.where((j) => j.status == 'Running').length;

  int get completed =>
      jobs.where((j) => j.status == 'Complete').length;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final saved = await LocalStorage.loadJobs();
    if (!mounted) return;

    setState(() {
      jobs = saved;
      loading = false;
    });
  }

  Future<void> saveData() async {
    await LocalStorage.saveJobs(jobs);
  }

  String generateId() {
    final now = DateTime.now();
    final number = (jobs.length + 1)
        .toString()
        .padLeft(3, '0');

    return 'QF-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-$number';
  }

  Future<void> addJob(
    String equipment,
    String location,
    String priority,
    String problem,
    List<String> photos,
  ) async {
    final job = Job(
      id: generateId(),
      equipment: equipment,
      location: location,
      priority: priority,
      problem: problem,
      created: DateTime.now().toString(),
      beforePhotos: photos,
    );

    setState(() {
      jobs.insert(0, job);
      page = 1;
    });

    await saveData();
  }

  Future<void> addPhotos(
    Job job,
    bool before,
  ) async {
    try {
      final images = await picker.pickMultiImage();

      if (images.isEmpty) return;

      final savedPaths = <String>[];

      for (final image in images) {
        savedPaths.add(
          await LocalStorage.savePhoto(image),
        );
      }

      setState(() {
        if (before) {
          job.beforePhotos.addAll(savedPaths);
        } else {
          job.afterPhotos.addAll(savedPaths);
        }
      });

      await saveData();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Photo Error: $error')),
      );
    }
  }

  Future<void> receiveJob(Job job) async {
    if (job.status != 'Pending') return;

    setState(() {
      job.status = 'Running';
      job.technician = widget.username;
    });

    await saveData();
  }

  Future<void> finishJob(
    Job job,
    String work,
  ) async {
    setState(() {
      job.status = 'Complete';
      job.workDone = work;
    });

    await saveData();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final pages = [
      dashboard(),
      jobList('Pending'),
      jobList('Running'),
      jobList('Complete'),
      historyPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: ink,
        foregroundColor: Colors.white,
        title: const Text('QUICK FIX ENGINEERING'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: loadData,
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: ink),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.build_circle,
                    color: gold,
                    size: 48,
                  ),
                  const Spacer(),
                  const Text(
                    'QUICK FIX ENGINEERING',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${widget.username} • ${widget.role}',
                    style: const TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            menu(Icons.home, 'Dashboard', 0),
            menu(Icons.pending_actions, 'Pending Jobs', 1),
            menu(Icons.engineering, 'Running Jobs', 2),
            menu(Icons.task_alt, 'Completed Jobs', 3),
            menu(Icons.history, 'Job History', 4),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LoginPage(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      body: pages[page],
      floatingActionButton: page == 0
          ? FloatingActionButton.extended(
              backgroundColor: gold,
              onPressed: newJob,
              icon: const Icon(Icons.add),
              label: const Text('New Complaint'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: (value) {
          setState(() => page = value);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.pending_actions),
            label: 'Pending',
          ),
          NavigationDestination(
            icon: Icon(Icons.engineering),
            label: 'Running',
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

  Widget menu(
    IconData icon,
    String title,
    int index,
  ) {
    return ListTile(
      leading: Icon(icon, color: gold),
      title: Text(title),
      onTap: () {
        Navigator.pop(context);
        setState(() => page = index);
      },
    );
  }

  Widget dashboard() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Welcome, ${widget.username}',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: ink,
          ),
        ),
        Text(widget.role),
        const SizedBox(height: 20),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          childAspectRatio: 1.5,
          children: [
            summary('Total Jobs', jobs.length, Colors.blue),
            summary('Pending', pending, Colors.red),
            summary('Running', running, gold),
            summary('Complete', completed, Colors.green),
          ],
        ),
        const SizedBox(height: 20),
        const Text(
          'Recent Jobs',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        ...jobs.take(3).map(jobCard),
      ],
    );
  }

  Widget summary(
    String title,
    int count,
    Color color,
  ) {
    return Card(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(title),
        ],
      ),
    );
  }

  void newJob() {
    final equipment = TextEditingController();
    final location = TextEditingController();
    final problem = TextEditingController();

    String priority = 'Normal';
    final photos = <String>[];

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(
          builder: (context, refresh) {
            return Scaffold(
              appBar: AppBar(
                title: const Text('New Job Card'),
              ),
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextField(
                    controller: equipment,
                    decoration: const InputDecoration(
                      labelText: 'Equipment Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: location,
                    decoration: const InputDecoration(
                      labelText: 'Location',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: priority,
                    decoration: const InputDecoration(
                      labelText: 'Priority',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      'Low',
                      'Normal',
                      'High',
                      'Emergency',
                    ].map((value) {
                      return DropdownMenuItem(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        refresh(() => priority = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: problem,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Problem Description',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 15),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final images =
                          await picker.pickMultiImage();

                      for (final image in images) {
                        photos.add(
                          await LocalStorage.savePhoto(image),
                        );
                      }

                      refresh(() {});
                    },
                    icon: const Icon(Icons.camera_alt),
                    label: Text(
                      'Before Photos (${photos.length})',
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: gold,
                      padding: const EdgeInsets.all(16),
                    ),
                    onPressed: () async {
                      if (equipment.text.trim().isEmpty ||
                          problem.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Equipment ও Problem লিখুন',
                            ),
                          ),
                        );
                        return;
                      }

                      await addJob(
                        equipment.text.trim(),
                        location.text.trim(),
                        priority,
                        problem.text.trim(),
                        photos,
                      );

                      if (context.mounted) {
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('SUBMIT JOB'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget jobList(String status) {
    final filtered = jobs
        .where((job) => job.status == status)
        .toList();

    if (filtered.isEmpty) {
      return Center(child: Text('No $status Jobs'));
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: filtered.map(jobCard).toList(),
    );
  }

  Widget jobCard(Job job) {
    final color = job.status == 'Complete'
        ? Colors.green
        : job.status == 'Running'
            ? gold
            : Colors.red;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    job.id,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Chip(
                  backgroundColor: color,
                  label: Text(
                    job.status,
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            Text('Equipment: ${job.equipment}'),
            Text('Location: ${job.location}'),
            Text('Priority: ${job.priority}'),
            Text('Problem: ${job.problem}'),
            Text('Date: ${job.created}'),
            if (job.technician.isNotEmpty)
              Text('Technician: ${job.technician}'),
            if (job.workDone.isNotEmpty)
              Text('Work Done: ${job.workDone}'),
            const SizedBox(height: 10),
            photoSection('Before Photos', job.beforePhotos),
            photoSection('After Photos', job.afterPhotos),
            if (job.status == 'Pending')
              FilledButton(
                onPressed: () => receiveJob(job),
                child: const Text('Receive Job'),
              ),
            if (job.status == 'Running' &&
                job.technician == widget.username)
              Column(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => addPhotos(job, false),
                    icon: const Icon(Icons.add_a_photo),
                    label: const Text('Add After Photos'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                    onPressed: () => showComplete(job),
                    child: const Text('Complete Job'),
                  ),
                ],
              ),
            if (job.status == 'Running' &&
                job.technician != widget.username)
              Text('Assigned to ${job.technician}'),
          ],
        ),
      ),
    );
  }

  Widget photoSection(
    String title,
    List<String> paths,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$title (${paths.length})',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        if (paths.isNotEmpty)
          SizedBox(
            height: 85,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: paths.map((path) {
                return Padding(
                  padding: const EdgeInsets.all(4),
                  child: Image.file(
                    File(path),
                    width: 85,
                    height: 85,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.broken_image),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  void showComplete(Job job) {
    final work = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Complete Job'),
        content: TextField(
          controller: work,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Work Done Description',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (work.text.trim().isEmpty) return;

              await finishJob(job, work.text.trim());

              if (context.mounted) {
                Navigator.pop(context);
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  Widget historyPage() {
    return HistoryView(jobs: jobs);
  }
}

class HistoryView extends StatefulWidget {
  final List<Job> jobs;

  const HistoryView({
    super.key,
    required this.jobs,
  });

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.jobs.where((job) {
      final content =
          '${job.id} ${job.equipment} ${job.problem} ${job.technician}'
              .toLowerCase();

      return content.contains(search.toLowerCase());
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search Job ID / Equipment / Problem',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              setState(() => search = value);
            },
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No Job History'))
              : ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final job = filtered[index];

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      child: ListTile(
                        title: Text(job.id),
                        subtitle: Text(
                          '${job.equipment}\n${job.status} • ${job.problem}',
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
