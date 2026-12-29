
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

const gold = Color(0xFFB78A35);
const ink = Color(0xFF30343A);
const paper = Color(0xFFF5F4F0);

const roles = [
  'Admin',
  'Mechanical Fitter',
  'Supervisor',
  'Assistant Supervisor',
  'Technician',
];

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
    List<String>? beforePhotos,
    List<String>? afterPhotos,
  })  : beforePhotos = beforePhotos ?? [],
        afterPhotos = afterPhotos ?? [];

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
      beforePhotos: List<String>.from(json['beforePhotos'] ?? []),
      afterPhotos: List<String>.from(json['afterPhotos'] ?? []),
    );
  }
}

class JobStorage {
  static const String storageKey = 'quick_fix_jobs';

  static Future<List<Job>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(storageKey);

    if (saved == null) return [];

    try {
      final List data = jsonDecode(saved);
      return data
          .map((item) => Job.fromJson(
              Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<Job> jobs) async {
    final prefs = await SharedPreferences.getInstance();
    final data = jobs.map((job) => job.toJson()).toList();
    await prefs.setString(storageKey, jsonEncode(data));
  }

  static Future<String> savePhoto(XFile photo) async {
    final directory = await getApplicationDocumentsDirectory();
    final photoDirectory =
        Directory('${directory.path}/quick_fix_photos');

    if (!await photoDirectory.exists()) {
      await photoDirectory.create(recursive: true);
    }

    final fileName =
        '${DateTime.now().microsecondsSinceEpoch}_${photo.name}';

    final savedFile =
        await File(photo.path).copy('${photoDirectory.path}/$fileName');

    return savedFile.path;
  }
}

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
        appBarTheme: const AppBarTheme(
          backgroundColor: ink,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: gold,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
                horizontal: 18, vertical: 13),
          ),
        ),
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
  final username = TextEditingController();
  final password = TextEditingController();
  String role = 'Technician';

  void login() {
    if (username.text.trim().isEmpty ||
        password.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter username and password'),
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
  void dispose() {
    username.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  const Icon(Icons.build_circle,
                      size: 75, color: gold),
                  const SizedBox(height: 12),
                  const Text(
                    'QUICK FIX ENGINEERING',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 21,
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
                  const SizedBox(height: 14),
                  TextField(
                    controller: password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock),
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: role,
                    decoration: const InputDecoration(
                      labelText: 'Select Role',
                      border: OutlineInputBorder(),
                    ),
                    items: roles.map((r) {
                      return DropdownMenuItem(
                        value: r,
                        child: Text(r),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => role = v);
                    },
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: login,
                      icon: const Icon(Icons.login),
                      label: const Text('LOGIN'),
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
  String currentPage = 'Home';

  @override
  void initState() {
    super.initState();
    loadJobs();
  }

  Future<void> loadJobs() async {
    final data = await JobStorage.load();
    if (!mounted) return;

    setState(() {
      jobs = data;
      loading = false;
    });
  }

  Future<void> saveJobs() async {
    await JobStorage.save(jobs);
    if (mounted) setState(() {});
  }

  int count(String status) {
    return jobs.where((j) => j.status == status).length;
  }

  void openPage(String page) {
    setState(() => currentPage = page);
    Navigator.pop(context);
  }

  Future<void> addJob() async {
    final result = await Navigator.push<Job>(
      context,
      MaterialPageRoute(
        builder: (_) => const NewJobPage(),
      ),
    );

    if (result != null) {
      setState(() => jobs.insert(0, result));
      await saveJobs();
    }
  }

  Future<void> receiveJob(Job job) async {
    if (job.status != 'Pending') return;

    setState(() {
      job.status = 'Running';
      job.technician = widget.username;
    });

    await saveJobs();
  }

  Future<void> completeJob(Job job, String work) async {
    if (work.trim().isEmpty) return;

    setState(() {
      job.status = 'Complete';
      job.workDone = work.trim();
    });

    await saveJobs();
  }

  Future<void> addPhotos(Job job, bool before) async {
    try {
      final picker = ImagePicker();
      final photos = await picker.pickMultiImage();

      if (photos.isEmpty) return;

      for (final photo in photos) {
        final path = await JobStorage.savePhoto(photo);

        if (before) {
          job.beforePhotos.add(path);
        } else {
          job.afterPhotos.add(path);
        }
      }

      await saveJobs();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo error: $e')),
        );
      }
    }
  }

  void showCompleteDialog(Job job) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Complete Job'),
          content: TextField(
            controller: controller,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Work Done Description',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (controller.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Write work details first'),
                    ),
                  );
                  return;
                }

                try {
                  await completeJob(job, controller.text);

                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Save error: $e')),
                    );
                  }
                }
              },
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );
  }

  void openJob(Job job) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JobDetailsPage(
          job: job,
          username: widget.username,
          onReceive: () => receiveJob(job),
          onComplete: () => showCompleteDialog(job),
          onAddBefore: () => addPhotos(job, true),
          onAddAfter: () => addPhotos(job, false),
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  List<Job> get visibleJobs {
    if (currentPage == 'Pending') {
      return jobs.where((j) => j.status == 'Pending').toList();
    }

    if (currentPage == 'Running') {
      return jobs.where((j) => j.status == 'Running').toList();
    }

    if (currentPage == 'Complete') {
      return jobs.where((j) => j.status == 'Complete').toList();
    }

    if (currentPage == 'Job History') {
      return jobs;
    }

    return [];
  }

  Widget summaryCard(
    String title,
    int number,
    Color color,
    IconData icon,
    String page,
  ) {
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => currentPage = page),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(height: 7),
                Text(
                  '$number',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget jobList() {
    final list = visibleJobs;

    if (list.isEmpty) {
      return const Center(
        child: Text(
          'No jobs found',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final job = list[index];

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            onTap: () => openJob(job),
            leading: CircleAvatar(
              backgroundColor: statusColor(job.status),
              child: const Icon(Icons.build, color: Colors.white),
            ),
            title: Text(
              job.equipment,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'ID: ${job.id}\n'
              'Location: ${job.location}\n'
              'Status: ${job.status}\n'
              '${job.technician.isEmpty ? '' : 'Technician: ${job.technician}'}',
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          currentPage == 'Home'
              ? 'QUICK FIX ENGINEERING'
              : currentPage,
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: loadJobs,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: ink),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.build_circle,
                      color: gold, size: 48),
                  SizedBox(height: 8),
                  Text(
                    'QUICK FIX ENGINEERING',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            drawerItem(Icons.home, 'Home'),
            drawerItem(Icons.report_problem, 'Pending'),
            drawerItem(Icons.play_circle, 'Running'),
            drawerItem(Icons.check_circle, 'Complete'),
            drawerItem(Icons.history, 'Job History'),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.person),
              title: Text('${widget.username} (${widget.role})'),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LoginPage(),
                  ),
                  (route) => false,
                );
              },
            ),
          ],
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : currentPage == 'Home'
              ? dashboard()
              : jobList(),
      floatingActionButton: currentPage == 'Home' ||
              currentPage == 'Pending'
          ? FloatingActionButton.extended(
              backgroundColor: gold,
              foregroundColor: Colors.white,
              onPressed: addJob,
              icon: const Icon(Icons.add),
              label: const Text('New Complaint'),
            )
          : null,
    );
  }

  Widget drawerItem(IconData icon, String page) {
    return ListTile(
      leading: Icon(icon),
      title: Text(page),
      selected: currentPage == page,
      onTap: () => openPage(page),
    );
  }

  Widget dashboard() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          color: ink,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome to QUICK FIX',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${widget.username} • ${widget.role}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            summaryCard(
              'Pending',
              count('Pending'),
              Colors.red,
              Icons.pending_actions,
              'Pending',
            ),
            summaryCard(
              'Running',
              count('Running'),
              gold,
              Icons.play_circle,
              'Running',
            ),
            summaryCard(
              'Complete',
              count('Complete'),
              Colors.green,
              Icons.check_circle,
              'Complete',
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Quick Menu',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        menuButton(
          Icons.report_problem,
          'New Complaint',
          addJob,
        ),
        menuButton(
          Icons.pending_actions,
          'Pending Jobs',
          () => setState(() => currentPage = 'Pending'),
        ),
        menuButton(
          Icons.play_circle,
          'Running Jobs',
          () => setState(() => currentPage = 'Running'),
        ),
        menuButton(
          Icons.check_circle,
          'Complete Jobs',
          () => setState(() => currentPage = 'Complete'),
        ),
        menuButton(
          Icons.history,
          'Job History',
          () => setState(() => currentPage = 'Job History'),
        ),
      ],
    );
  }

  Widget menuButton(
    IconData icon,
    String title,
    VoidCallback action,
  ) {
    return Card(
      child: ListTile(
        onTap: action,
        leading: Icon(icon, color: gold),
        title: Text(title),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }
}

Color statusColor(String status) {
  switch (status) {
    case 'Running':
      return gold;
    case 'Complete':
      return Colors.green;
    default:
      return Colors.red;
  }
}

class NewJobPage extends StatefulWidget {
  const NewJobPage({super.key});

  @override
  State<NewJobPage> createState() => _NewJobPageState();
}

class _NewJobPageState extends State<NewJobPage> {
  final equipment = TextEditingController();
  final location = TextEditingController();
  final problem = TextEditingController();

  String priority = 'Normal';
  List<String> photos = [];

  Future<void> addPhoto() async {
    try {
      final picker = ImagePicker();
      final selected = await picker.pickMultiImage();

      for (final photo in selected) {
        photos.add(await JobStorage.savePhoto(photo));
      }

      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo error: $e')),
        );
      }
    }
  }

  void submit() {
    if (equipment.text.trim().isEmpty ||
        location.text.trim().isEmpty ||
        problem.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fill all required fields'),
        ),
      );
      return;
    }

    final now = DateTime.now();

    final job = Job(
      id: 'JF-${now.millisecondsSinceEpoch}',
      equipment: equipment.text.trim(),
      location: location.text.trim(),
      priority: priority,
      problem: problem.text.trim(),
      created: now.toString().substring(0, 16),
      beforePhotos: photos,
    );

    Navigator.pop(context, job);
  }

  @override
  void dispose() {
    equipment.dispose();
    location.dispose();
    problem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Complaint')),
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
            items: ['Low', 'Normal', 'High', 'Emergency']
                .map((p) => DropdownMenuItem(
                      value: p,
                      child: Text(p),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => priority = v);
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
            onPressed: addPhoto,
            icon: const Icon(Icons.add_a_photo),
            label: Text('Add Before Photos (${photos.length})'),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: submit,
            icon: const Icon(Icons.save),
            label: const Text('SUBMIT COMPLAINT'),
          ),
        ],
      ),
    );
  }
}

class JobDetailsPage extends StatefulWidget {
  final Job job;
  final String username;
  final Future<void> Function() onReceive;
  final VoidCallback onComplete;
  final VoidCallback onAddBefore;
  final VoidCallback onAddAfter;

  const JobDetailsPage({
    super.key,
    required this.job,
    required this.username,
    required this.onReceive,
    required this.onComplete,
    required this.onAddBefore,
    required this.onAddAfter,
  });

  @override
  State<JobDetailsPage> createState() => _JobDetailsPageState();
}

class _JobDetailsPageState extends State<JobDetailsPage> {
  bool receiving = false;

  Widget photoSection(String title, List<String> paths) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$title (${paths.length})',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        if (paths.isEmpty)
          const Text('No photos added')
        else
          SizedBox(
            height: 95,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: paths.map((path) {
                final file = File(path);

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: file.existsSync()
                      ? Image.file(
                          file,
                          width: 100,
                          height: 90,
                          fit: BoxFit.cover,
                        )
                      : const SizedBox(
                          width: 100,
                          child: Icon(Icons.broken_image),
                        ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final isAssigned = job.technician == widget.username;

    return Scaffold(
      appBar: AppBar(title: Text('Job ${job.id}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job.equipment,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  detail('Job ID', job.id),
                  detail('Location', job.location),
                  detail('Priority', job.priority),
                  detail('Date', job.created),
                  detail('Status', job.status),
                  detail(
                    'Technician',
                    job.technician.isEmpty
                        ? 'Not assigned'
                        : job.technician,
                  ),
                  const Divider(),
                  const Text(
                    'Problem Description',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Text(job.problem),
                ],
              ),
            ),
          ),
          const SizedBox(height: 15),
          photoSection('Before Photos', job.beforePhotos),
          if (job.status == 'Pending') ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: receiving
                  ? null
                  : () async {
                      setState(() => receiving = true);
                      await widget.onReceive();
                      if (mounted) setState(() {});
                    },
              icon: const Icon(Icons.play_arrow),
              label: const Text('RECEIVE JOB'),
            ),
          ],
          if (job.status == 'Running' && isAssigned) ...[
            const SizedBox(height: 18),
            photoSection('After Photos', job.afterPhotos),
            OutlinedButton.icon(
              onPressed: widget.onAddAfter,
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Add After Photos'),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.green,
              ),
              onPressed: widget.onComplete,
              icon: const Icon(Icons.check_circle),
              label: const Text('COMPLETE JOB'),
            ),
          ],
          if (job.status == 'Running' && !isAssigned) ...[
            const SizedBox(height: 12),
            Text(
              'Assigned to ${job.technician}. '
              'Login with this same username to complete the job.',
              style: const TextStyle(color: Colors.orange),
            ),
          ],
          if (job.status == 'Complete') ...[
            const SizedBox(height: 15),
            const Text(
              'Work Done Description',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            Text(job.workDone),
            const SizedBox(height: 15),
            photoSection('After Photos', job.afterPhotos),
            const SizedBox(height: 12),
            const Text(
              'JOB COMPLETED',
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget detail(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 95,
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
