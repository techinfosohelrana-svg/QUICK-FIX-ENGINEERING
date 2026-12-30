
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
void main() async {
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
const List<String> jobLocations = [
  'Filling Station-1',
  'LPG Pump House',
  'Tank Area',
  'Workshop',
  'LPG Jetty',
  'Compressor Room',
  'MCC Room',
  'Fire Pump House',
  'Generator House',
  'Other',
];

// ================= USER MANAGEMENT =================

class UserAccount {
  String username;
  String password;
  String role;
  bool active;

  UserAccount({
    required this.username,
    required this.password,
    required this.role,
    this.active = true,
  });

  Map<String, dynamic> toJson() => {
    'username': username,
    'password': password,
    'role': role,
    'active': active,
  };

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    return UserAccount(
      username: json['username'] ?? '',
      password: json['password'] ?? '',
      role: json['role'] ?? 'Technician',
      active: json['active'] ?? true,
    );
  }
}

class UserStorage {
  static const String storageKey = 'quick_fix_users';

  static Future<List<UserAccount>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(storageKey);

    if (saved == null) {
      final admin = UserAccount(
        username: 'admin',
        password: 'admin123',
        role: 'Admin',
      );
      await save([admin]);
      return [admin];
    }

    final List data = jsonDecode(saved);
    return data
        .map((e) => UserAccount.fromJson(
            Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> save(List<UserAccount> users) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode(users.map((u) => u.toJson()).toList()),
    );
  }

  static Future<UserAccount?> authenticate(
    String username,
    String password,
    String role,
  ) async {
    final users = await load();

    for (final user in users) {
      if (user.active &&
          user.username.toLowerCase() == username.trim().toLowerCase() &&
          user.password == password &&
          user.role == role) {
        return user;
      }
    }
    return null;
  }
}

// ================= JOB MODEL =================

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

// ================= LOGIN SESSION =================

class SessionStorage {
  static const String usernameKey = 'quick_fix_username';
  static const String roleKey = 'quick_fix_role';

  static Future<void> save(String username, String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(usernameKey, username);
    await prefs.setString(roleKey, role);
  }

  static Future<Map<String, String>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString(usernameKey);
    final role = prefs.getString(roleKey);

    if (username == null || role == null) return null;

    return {'username': username, 'role': role};
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(usernameKey);
    await prefs.remove(roleKey);
  }
}

// ================= LOCAL STORAGE =================

class JobStorage {
  static const String storageKey = 'quick_fix_jobs';

  static Future<List<Job>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(storageKey);

    if (saved == null) return [];

    try {
      final List data = jsonDecode(saved);
      return data
          .map((item) => Job.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      debugPrint('Load error: $e');
      return [];
    }
  }

  static Future<void> save(List<Job> jobs) async {
    final prefs = await SharedPreferences.getInstance();
    final data = jobs.map((job) => job.toJson()).toList();

    final success =
        await prefs.setString(storageKey, jsonEncode(data));

    if (!success) throw Exception('Could not save jobs');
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

    final savedFile = await File(photo.path)
        .copy('${photoDirectory.path}/$fileName');

    return savedFile.path;
  }
}

// ================= APP =================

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
              horizontal: 18,
              vertical: 13,
            ),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// ================= AUTO LOGIN =================

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<Map<String, String>?> session;

  @override
  void initState() {
    super.initState();
    session = SessionStorage.load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, String>?>(
      future: session,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError || snapshot.data == null) {
          return const LoginPage();
        }

        final data = snapshot.data!;

        return HomePage(
          username: data['username']!,
          role: data['role']!,
        );
      },
    );
  }
}

// ================= LOGIN PAGE =================

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final username = TextEditingController();
  final password = TextEditingController();

  String role = 'Technician';
  bool loggingIn = false;

  
Future<void> login() async {
  if (loggingIn) return;

  if (username.text.trim().isEmpty ||
      password.text.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Enter username and password'),
      ),
    );
    return;
  }

  setState(() => loggingIn = true);

  try {
    final user = await UserStorage.authenticate(
      username.text.trim(),
      password.text,
      role,
    );

    if (!mounted) return;

    if (user == null) {
      setState(() => loggingIn = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid username, password or role'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    await SessionStorage.save(user.username, user.role);

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => HomePage(
          username: user.username,
          role: user.role,
        ),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    setState(() => loggingIn = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Login error: $e')),
    );
  }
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
                  Image.asset(
                    'assets/quick_fix_logo.png',
                    width: 230,
                    height: 150,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.build_circle,
                        size: 75,
                        color: gold,
                      );
                    },
                  ),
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
                      onPressed: loggingIn ? null : login,
                      icon: const Icon(Icons.login),
                      label: Text(
                        loggingIn ? 'PLEASE WAIT...' : 'LOGIN',
                      ),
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

// ================= HOME PAGE =================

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
    try {
      final data = await JobStorage.load();

      if (!mounted) return;

      setState(() {
        jobs = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Load error: $e')),
      );
    }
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
      MaterialPageRoute(builder: (_) => const NewJobPage()),
    );

    if (!mounted) return;

    if (result != null) {
      setState(() => jobs.insert(0, result));

      try {
        await saveJobs();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Complaint submitted successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Save error: $e')),
          );
        }
      }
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
    if (work.trim().isEmpty) {
      throw Exception('Work description is empty');
    }

    final oldStatus = job.status;
    final oldWork = job.workDone;

    setState(() {
      job.status = 'Complete';
      job.workDone = work.trim();
    });

    try {
      await saveJobs();
    } catch (e) {
      job.status = oldStatus;
      job.workDone = oldWork;

      if (mounted) setState(() {});
      rethrow;
    }
  }

  Future<void> addPhotos(Job job, bool before) async {
    try {
      final picker = ImagePicker();
      final photos = await picker.pickMultiImage();

      if (photos.isEmpty) return;

      final savedPaths = <String>[];

      for (final photo in photos) {
        final path = await JobStorage.savePhoto(photo);
        savedPaths.add(path);
      }

      if (before) {
        job.beforePhotos.addAll(savedPaths);
      } else {
        job.afterPhotos.addAll(savedPaths);
      }

      await saveJobs();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${savedPaths.length} photo(s) saved successfully',
            ),
            backgroundColor: Colors.green,
          ),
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

  // ================= EXIT CONFIRMATION =================

  Future<bool> confirmExit() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Exit QUICK FIX?'),
          content: const Text(
            'Do you want to close the application?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('CANCEL'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('EXIT'),
            ),
          ],
        );
      },
    );

    if (shouldExit == true) {
      SystemNavigator.pop();
      return true;
    }

    return false;
  }

  // ================= COMPLETE JOB DIALOG =================

  Future<void> showCompleteDialog(Job job) async {
    final controller = TextEditingController();
    bool completed = false;
    bool saving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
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
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (controller.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Write work details first'),
                              ),
                            );
                            return;
                          }

                          setDialogState(() => saving = true);

                          try {
                            await completeJob(job, controller.text);
                            completed = true;

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() => saving = false);
                            }

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Save error: $e'),
                                ),
                              );
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Submit'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();

    // FIX: Do not pop the Job Details page here.
    if (completed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Job completed successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  // ================= OPEN JOB =================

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

    if (currentPage == 'Job History') return jobs;

    return [];
  }

  // ================= SUMMARY CARD =================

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

  // ================= JOB LIST =================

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

  // ================= HOME BUILD =================

  
  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: confirmExit,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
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
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Menu',
                icon: const Icon(Icons.menu),
                onPressed: () {
                  Scaffold.of(context).openDrawer();
                },
              ),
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
                    Icon(Icons.build_circle, color: gold, size: 48),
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

              if (widget.role == 'Admin')
                ListTile(
                  leading: const Icon(Icons.manage_accounts),
                  title: const Text('User Management'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const UserManagementPage(),
                      ),
                    );
                  },
                ),

              const Divider(),
              ListTile(
                leading: const Icon(Icons.person),
                title: Text('${widget.username} (${widget.role})'),
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: () async {
                  await SessionStorage.clear();

                  if (!mounted) return;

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
        floatingActionButton:
            currentPage == 'Home' || currentPage == 'Pending'
                ? FloatingActionButton.extended(
                    backgroundColor: gold,
                    foregroundColor: Colors.white,
                    onPressed: addJob,
                    icon: const Icon(Icons.add),
                    label: const Text('New Complaint'),
                  )
                : null,
      ),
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


  // ================= DASHBOARD =================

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
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        menuButton(Icons.report_problem, 'New Complaint', addJob),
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

// ================= USER MANAGEMENT PAGE =================

class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key});

  @override
  State<UserManagementPage> createState() =>
      _UserManagementPageState();
}

class _UserManagementPageState
    extends State<UserManagementPage> {
  List<UserAccount> users = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadUsers();
  }

  Future<void> loadUsers() async {
    final data = await UserStorage.load();

    if (!mounted) return;

    setState(() {
      users = data;
      loading = false;
    });
  }

  Future<void> saveUsers() async {
    await UserStorage.save(users);
    if (mounted) setState(() {});
  }

  Future<void> showUserDialog({UserAccount? user}) async {
    final usernameController =
        TextEditingController(text: user?.username ?? '');

    final passwordController =
        TextEditingController(text: user?.password ?? '');

    String selectedRole = user?.role ?? 'Technician';
    bool active = user?.active ?? true;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                user == null ? 'Create New User' : 'Edit User',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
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
                        labelText: 'User Role',
                        border: OutlineInputBorder(),
                      ),
                      items: roles.map((role) {
                        return DropdownMenuItem(
                          value: role,
                          child: Text(role),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedRole = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active User'),
                      value: active,
                      onChanged: (value) {
                        setDialogState(() {
                          active = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final name =
                        usernameController.text.trim();
                    final pass = passwordController.text;

                    if (name.isEmpty || pass.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Enter username and password',
                          ),
                        ),
                      );
                      return;
                    }

                    final duplicate = users.any((u) =>
                        u.username.toLowerCase() ==
                            name.toLowerCase() &&
                        u != user);

                    if (duplicate) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Username already exists'),
                        ),
                      );
                      return;
                    }

                    if (user == null && users.length >= 10) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Maximum 10 users allowed',
                          ),
                        ),
                      );
                      return;
                    }

                    final adminCount = users.where((u) =>
                        u.role == 'Admin' && u.active).length;

                    if (user != null &&
                        user.role == 'Admin' &&
                        user.active &&
                        (!active || selectedRole != 'Admin') &&
                        adminCount <= 1) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'At least one active Admin is required',
                          ),
                        ),
                      );
                      return;
                    }

                    if (user == null) {
                      users.add(
                        UserAccount(
                          username: name,
                          password: pass,
                          role: selectedRole,
                          active: active,
                        ),
                      );
                    } else {
                      user.username = name;
                      user.password = pass;
                      user.role = selectedRole;
                      user.active = active;
                    }

                    await saveUsers();

                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }
                  },
                  child: const Text('Save User'),
                ),
              ],
            );
          },
        );
      },
    );

    usernameController.dispose();
    passwordController.dispose();
  }

  Future<void> deleteUser(UserAccount user) async {
    final adminCount = users.where((u) =>
        u.role == 'Admin' && u.active).length;

    if (user.role == 'Admin' &&
        user.active &&
        adminCount <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot delete the last active Admin'),
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User?'),
        content: Text(
          'Delete ${user.username}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      users.remove(user);
      await saveUsers();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.people,
                        color: gold,
                        size: 32,
                      ),
                      title: const Text('Total Users'),
                      trailing: Text(
                        '${users.length} / 10',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: users.isEmpty
                      ? const Center(
                          child: Text('No users found'),
                        )
                      : ListView.builder(
                          itemCount: users.length,
                          itemBuilder: (context, index) {
                            final user = users[index];

                            return Card(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: user.active
                                      ? gold
                                      : Colors.grey,
                                  child: const Icon(
                                    Icons.person,
                                    color: Colors.white,
                                  ),
                                ),
                                title: Text(user.username),
                                subtitle: Text(
                                  '${user.role} • '
                                  '${user.active ? 'Active' : 'Inactive'}',
                                ),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      showUserDialog(user: user);
                                    } else if (value == 'delete') {
                                      deleteUser(user);
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit User'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete User'),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: gold,
        foregroundColor: Colors.white,
        onPressed: () => showUserDialog(),
        icon: const Icon(Icons.person_add),
        label: const Text('Add User'),
      ),
    );
  }
}


// ================= STATUS COLOR =================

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

// ================= NEW JOB PAGE =================

class NewJobPage extends StatefulWidget {
  const NewJobPage({super.key});

  @override
  State<NewJobPage> createState() => _NewJobPageState();
}

class _NewJobPageState extends State<NewJobPage> {
  final equipment = TextEditingController();
  final otherLocation = TextEditingController();
  final problem = TextEditingController();

  String selectedLocation = jobLocations.first;
  String priority = 'Normal';

  List<String> photos = [];
  bool saving = false;

  Future<void> addPhoto() async {
    try {
      final picker = ImagePicker();
      final selected = await picker.pickMultiImage();

      if (selected.isEmpty) return;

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
    if (saving) return;

    final finalLocation = selectedLocation == 'Other'
        ? otherLocation.text.trim()
        : selectedLocation;

    if (equipment.text.trim().isEmpty ||
        finalLocation.isEmpty ||
        problem.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fill all required fields'),
        ),
      );
      return;
    }

    setState(() => saving = true);

    final now = DateTime.now();

    final job = Job(
      id: 'JF-${now.millisecondsSinceEpoch}',
      equipment: equipment.text.trim(),
      location: finalLocation,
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
    otherLocation.dispose();
    problem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Complaint'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: equipment,
            decoration: const InputDecoration(
              labelText: 'Equipment Name',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.build),
            ),
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: selectedLocation,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Select Location',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.location_on),
            ),
            items: jobLocations.map((location) {
              return DropdownMenuItem<String>(
                value: location,
                child: Text(location),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  selectedLocation = value;
                });
              }
            },
          ),

          if (selectedLocation == 'Other') ...[
            const SizedBox(height: 12),
            TextField(
              controller: otherLocation,
              decoration: const InputDecoration(
                labelText: 'Enter Custom Location',
                hintText: 'Write location name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.edit_location),
              ),
            ),
          ],

          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: priority,
            decoration: const InputDecoration(
              labelText: 'Priority',
              border: OutlineInputBorder(),
            ),
            items: ['Low', 'Normal', 'High', 'Emergency']
                .map(
                  (p) => DropdownMenuItem(
                    value: p,
                    child: Text(p),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() => priority = v);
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
            onPressed: addPhoto,
            icon: const Icon(Icons.add_a_photo),
            label: Text('Add Before Photos (${photos.length})'),
          ),

          const SizedBox(height: 18),

          FilledButton.icon(
            onPressed: saving ? null : submit,
            icon: const Icon(Icons.save),
            label: const Text('SUBMIT COMPLAINT'),
          ),
        ],
      ),
    );
  }
}
// ================= PDF JOB REPORT =================

Future<Uint8List> createJobPdf(Job job) async {
  final pdf = pw.Document();

  Future<List<pw.Widget>> loadPhotos(List<String> paths) async {
    final widgets = <pw.Widget>[];

    for (final path in paths) {
      try {
        final file = File(path);

        if (await file.exists()) {
          final bytes = await file.readAsBytes();

          widgets.add(
            pw.Container(
              width: 220,
              height: 145,
              margin: const pw.EdgeInsets.all(5),
              child: pw.Image(
                pw.MemoryImage(bytes),
                fit: pw.BoxFit.cover,
              ),
            ),
          );
        }
      } catch (e) {
        debugPrint('PDF photo error: $e');
      }
    }

    return widgets;
  }

  final beforeWidgets = await loadPhotos(job.beforePhotos);
  final afterWidgets = await loadPhotos(job.afterPhotos);

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (context) => [
        pw.Center(
          child: pw.Text(
            'QUICK FIX ENGINEERING',
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),

        pw.SizedBox(height: 5),

        pw.Center(
          child: pw.Text(
            'MECHANICAL MAINTENANCE JOB REPORT',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),

        pw.Divider(),

        pw.SizedBox(height: 12),

        pw.Text(
          'JOB INFORMATION',
          style: pw.TextStyle(
            fontSize: 15,
            fontWeight: pw.FontWeight.bold,
          ),
        ),

        pw.SizedBox(height: 8),

        pdfRow('Job Number', job.id),
        pdfRow('Equipment Name', job.equipment),
        pdfRow('Location', job.location),
        pdfRow('Priority', job.priority),
        pdfRow('Date', job.created),
        pdfRow('Technician', job.technician.isEmpty
            ? 'Not assigned'
            : job.technician),
        pdfRow('Job Status', job.status),

        pw.SizedBox(height: 15),

        pw.Text(
          'PROBLEM DESCRIPTION',
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 13,
          ),
        ),

        pw.SizedBox(height: 6),
        pw.Text(job.problem),

        pw.SizedBox(height: 15),

        pw.Text(
          'WORK DONE',
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 13,
          ),
        ),

        pw.SizedBox(height: 6),
        pw.Text(
          job.workDone.isEmpty
              ? 'Work not completed yet'
              : job.workDone,
        ),

        pw.SizedBox(height: 18),

        pw.Text(
          'BEFORE PHOTOS (${beforeWidgets.length})',
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 13,
          ),
        ),

        pw.SizedBox(height: 8),

        if (beforeWidgets.isEmpty)
          pw.Text('No before photos available'),

        pw.Wrap(children: beforeWidgets),

        pw.SizedBox(height: 18),

        pw.Text(
          'AFTER PHOTOS (${afterWidgets.length})',
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 13,
          ),
        ),

        pw.SizedBox(height: 8),

        if (afterWidgets.isEmpty)
          pw.Text('No after photos available'),

        pw.Wrap(children: afterWidgets),

        pw.SizedBox(height: 30),

        pw.Divider(),

        pw.Center(
          child: pw.Text(
            'QUICK FIX ENGINEERING',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  );

  return pdf.save();
}

pw.Widget pdfRow(String title, String value) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 4),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 115,
          child: pw.Text(
            title,
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.Expanded(
          child: pw.Text(value),
        ),
      ],
    ),
  );
}
// ================= JOB DETAILS PAGE =================

class JobDetailsPage extends StatefulWidget {
  final Job job;
  final String username;
  final Future<void> Function() onReceive;
  final Future<void> Function() onComplete;
  final Future<void> Function() onAddBefore;
  final Future<void> Function() onAddAfter;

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
  bool uploading = false;
  bool completing = false;
  
// ================= PDF ACTIONS =================

Future<void> previewPdf() async {
  try {
    final Uint8List bytes = await createJobPdf(widget.job);

    await Printing.layoutPdf(
      onLayout: (format) async => bytes,
    );
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF error: $e')),
      );
    }
  }
}

Future<void> savePdf() async {
  try {
    final Uint8List bytes = await createJobPdf(widget.job);

    final directory = await getApplicationDocumentsDirectory();

    final reportDirectory =
        Directory('${directory.path}/quick_fix_reports');

    if (!await reportDirectory.exists()) {
      await reportDirectory.create(recursive: true);
    }

    final file = File(
      '${reportDirectory.path}/${widget.job.id}.pdf',
    );

    await file.writeAsBytes(bytes, flush: true);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF saved: ${file.path}'),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF save error: $e')),
      );
    }
  }
}

Future<void> sharePdf() async {
  try {
    final Uint8List bytes = await createJobPdf(widget.job);

    await Printing.sharePdf(
      bytes: bytes,
      filename: '${widget.job.id}.pdf',
    );
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF share error: $e')),
      );
    }
  }
}
  // ================= PHOTO SECTION =================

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
            height: 100,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: paths.map((path) {
                final file = File(path);

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: file.existsSync()
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            file,
                            width: 110,
                            height: 95,
                            fit: BoxFit.cover,
                          ),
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

  // ================= BUILD =================

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final isAssigned = job.technician == widget.username;

    return Scaffold(
      appBar: AppBar(
        title: Text('Job ${job.id}'),
      ),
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

          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'JOB REPORT (PDF)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),

                  const SizedBox(height: 10),

                  FilledButton.icon(
                    onPressed: previewPdf,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Preview / Print PDF'),
                  ),

                  const SizedBox(height: 8),

                  OutlinedButton.icon(
                    onPressed: savePdf,
                    icon: const Icon(Icons.save),
                    label: const Text('Save PDF'),
                  ),

                  const SizedBox(height: 8),

                  OutlinedButton.icon(
                    onPressed: sharePdf,
                    icon: const Icon(Icons.share),
                    label: const Text('Share PDF'),
                  ),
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

                      try {
                        await widget.onReceive();
                        if (mounted) setState(() {});
                      } finally {
                        if (mounted) {
                          setState(() => receiving = false);
                        }
                      }
                    },
              icon: const Icon(Icons.play_arrow),
              label: Text(
                receiving ? 'Receiving...' : 'RECEIVE JOB',
              ),
            ),
          ],

          if (job.status == 'Running' && isAssigned) ...[
            const SizedBox(height: 18),

            photoSection('After Photos', job.afterPhotos),

            OutlinedButton.icon(
              onPressed: uploading
                  ? null
                  : () async {
                      setState(() => uploading = true);

                      try {
                        await widget.onAddAfter();
                        if (mounted) setState(() {});
                      } finally {
                        if (mounted) {
                          setState(() => uploading = false);
                        }
                      }
                    },
              icon: uploading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_a_photo),
              label: Text(
                uploading ? 'Uploading...' : 'Add After Photos',
              ),
            ),

            const SizedBox(height: 12),

            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.green,
              ),
              onPressed: completing
                  ? null
                  : () async {
                      setState(() => completing = true);

                      try {
                        await widget.onComplete();

                        // Refresh this page after completion.
                        if (mounted) setState(() {});
                      } finally {
                        if (mounted) {
                          setState(() => completing = false);
                        }
                      }
                    },
              icon: completing
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle),
              label: Text(
                completing ? 'Completing...' : 'COMPLETE JOB',
              ),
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
