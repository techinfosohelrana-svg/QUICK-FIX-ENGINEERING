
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

// ================= USER MANAGEMENT MODEL =================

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
    return data.map((e) {
      return UserAccount.fromJson(Map<String, dynamic>.from(e));
    }).toList();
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
          user.username.toLowerCase() ==
              username.trim().toLowerCase() &&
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
      return data.map((item) {
        return Job.fromJson(Map<String, dynamic>.from(item));
      }).toList();
    } catch (e) {
      debugPrint('Load error: $e');
      return [];
    }
  }

  static Future<void> save(List<Job> jobs) async {
    final prefs = await SharedPreferences.getInstance();
    final data = jobs.map((job) => job.toJson()).toList();

    final success = await prefs.setString(
      storageKey,
      jsonEncode(data),
    );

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

    final savedFile = await File(photo.path).copy(
      '${photoDirectory.path}/$fileName',
    );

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
  bool showPassword = false;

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

  Widget roleTile(
    String value,
    IconData icon,
    String subtitle,
  ) {
    final selected = role == value;

    return InkWell(
      onTap: () => setState(() => role = value),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: selected ? gold : paper,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? Colors.white : gold,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 29,
              color: selected ? Colors.white : ink,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      color: selected ? Colors.white : ink,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: selected
                          ? Colors.white70
                          : Colors.black54,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle
                  : Icons.arrow_forward_ios,
              size: 19,
              color: selected ? Colors.white : gold,
            ),
          ],
        ),
      ),
    );
  }

  Widget rolePanel() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF171A20),
            Color(0xFF343942),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.all(Radius.circular(22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.factory, color: gold, size: 45),
          const SizedBox(height: 12),
          const Text(
            'Keep Our Plant Running...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.bold,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'SELECT YOUR ROLE',
            style: TextStyle(
              color: gold,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          roleTile('Admin', Icons.admin_panel_settings, 'Full Access'),
          roleTile('Mechanical Fitter', Icons.settings, 'Maintenance & Fitting'),
          roleTile('Supervisor', Icons.groups, 'Manage Team & Jobs'),
          roleTile('Assistant Supervisor', Icons.engineering, 'Support & Coordinate'),
          roleTile('Technician', Icons.construction, 'Execute Jobs'),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.verified_user, color: gold, size: 34),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Together for a Reliable & Efficient Operation',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget loginPanel() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF7),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: gold.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Image.asset(
            'assets/quick_fix_logo.png',
            width: 190,
            height: 145,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(
                Icons.build_circle,
                color: gold,
                size: 85,
              );
            },
          ),
          const Text(
            'QUICK FIX',
            style: TextStyle(
              color: ink,
              fontSize: 29,
              fontWeight: FontWeight.w900,
            ),
          ),
          const Text(
            'ENGINEERING',
            style: TextStyle(
              color: gold,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const Text(
            'Smart Maintenance • Better Performance',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 28),
          TextField(
            controller: username,
            decoration: InputDecoration(
              labelText: 'Username',
              prefixIcon: const Icon(Icons.person),
              filled: true,
              fillColor: paper,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: password,
            obscureText: !showPassword,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() => showPassword = !showPassword);
                },
                icon: Icon(
                  showPassword
                      ? Icons.visibility
                      : Icons.visibility_off,
                ),
              ),
              filled: true,
              fillColor: paper,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.check_box, color: gold),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Remember Me',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                role,
                style: const TextStyle(
                  color: gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: gold,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: loggingIn ? null : login,
              icon: const Icon(Icons.login),
              label: Text(
                loggingIn ? 'PLEASE WAIT...' : 'LOGIN',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'QUICK FIX ENGINEERING',
            style: TextStyle(
              color: ink,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            'Version 1.0.0',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paper,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 850;

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1150),
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(flex: 5, child: rolePanel()),
                            const SizedBox(width: 15),
                            Expanded(flex: 5, child: loginPanel()),
                          ],
                        )
                      : Column(
                          children: [
                            rolePanel(),
                            const SizedBox(height: 14),
                            loginPanel(),
                          ],
                        ),
                ),
              ),
            );
          },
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

  bool get isAdmin => widget.role == 'Admin';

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
    return jobs.where((job) => job.status == status).length;
  }

  void setPage(String page) {
    setState(() => currentPage = page);
  }

  Future<void> drawerItem(String page) async {
    Navigator.pop(context);

    if (page == 'New Complaint') {
      await addJob();
      return;
    }

    if (page == 'User Management') {
      if (!isAdmin) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const UserManagementPage(),
        ),
      );
      return;
    }

    setPage(page);
  }

  Future<void> addJob() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NewJobPage(
          onSave: (Job newJob) async {
            jobs.insert(0, newJob);
            await saveJobs();
          },
        ),
      ),
    );

    await loadJobs();
  }

  Future<void> receiveJob(Job job) async {
    if (job.status != 'Pending') return;

    setState(() {
      job.status = 'Running';
      job.technician = widget.username;
    });

    await saveJobs();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Job received successfully'),
        ),
      );
    }
  }

  Future<void> completeJob(Job job, String workDone) async {
    final oldStatus = job.status;
    final oldWorkDone = job.workDone;

    try {
      setState(() {
        job.status = 'Complete';
        job.workDone = workDone;
      });

      await saveJobs();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Job completed successfully'),
          ),
        );
      }
    } catch (e) {
      job.status = oldStatus;
      job.workDone = oldWorkDone;
      await loadJobs();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Update error: $e')),
        );
      }
    }
  }

  Future<void> addPhotos(Job job, bool isBefore) async {
    try {
      final picker = ImagePicker();
      final images = await picker.pickMultiImage(imageQuality: 75);

      if (images.isEmpty) return;

      for (final image in images) {
        final savedPath = await JobStorage.savePhoto(image);

        if (isBefore) {
          job.beforePhotos.add(savedPath);
        } else {
          job.afterPhotos.add(savedPath);
        }
      }

      await saveJobs();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photos added successfully')),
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

  Future<bool> confirmExit() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: paper,
        title: const Text('Exit QUICK FIX?'),
        content: const Text('Do you want to close the application?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  Future<void> logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: paper,
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await SessionStorage.clear();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    }
  }

  List<Job> get visibleJobs {
    if (currentPage == 'Pending Jobs') {
      return jobs.where((j) => j.status == 'Pending').toList();
    }

    if (currentPage == 'Running Jobs') {
      return jobs.where((j) => j.status == 'Running').toList();
    }

    if (currentPage == 'Completed Jobs') {
      return jobs.where((j) => j.status == 'Complete').toList();
    }

    return jobs;
  }

  Color statusColor(String status) {
    switch (status) {
      case 'Running':
        return Colors.orange;
      case 'Complete':
        return Colors.green;
      default:
        return Colors.redAccent;
    }
  }

  Widget statCard(
    String title,
    int value,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF172638),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 27),
            const SizedBox(height: 14),
            Text(
              value.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 27,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget menuButton(
    String title,
    IconData icon,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFF172638),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: gold.withOpacity(0.25)),
        ),
        child: Column(
          children: [
            Icon(icon, color: gold, size: 28),
            const SizedBox(height: 9),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget dashboard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 650;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF172638),
                      Color(0xFF263D55),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: gold.withOpacity(0.55)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'QUICK FIX ENGINEERING',
                            style: TextStyle(
                              color: gold,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Welcome, ${widget.username}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.role,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Image.asset(
                      'assets/quick_fix_logo.png',
                      width: 65,
                      height: 65,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.engineering,
                        color: gold,
                        size: 55,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'MAINTENANCE OVERVIEW',
                style: TextStyle(
                  color: gold,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: wide ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: wide ? 1.35 : 1.45,
                children: [
                  statCard(
                    'Total Jobs',
                    jobs.length,
                    Icons.assignment,
                    gold,
                    () => setPage('All Jobs'),
                  ),
                  statCard(
                    'Pending Jobs',
                    count('Pending'),
                    Icons.pending_actions,
                    Colors.redAccent,
                    () => setPage('Pending Jobs'),
                  ),
                  statCard(
                    'Running Jobs',
                    count('Running'),
                    Icons.engineering,
                    Colors.orange,
                    () => setPage('Running Jobs'),
                  ),
                  statCard(
                    'Completed Jobs',
                    count('Complete'),
                    Icons.task_alt,
                    Colors.green,
                    () => setPage('Completed Jobs'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'QUICK ACCESS',
                style: TextStyle(
                  color: gold,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: wide ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.45,
                children: [
                  menuButton(
                    'New Complaint',
                    Icons.add_circle_outline,
                    addJob,
                  ),
                  menuButton(
                    'All Jobs',
                    Icons.assignment_outlined,
                    () => setPage('All Jobs'),
                  ),
                  menuButton(
                    'Running Jobs',
                    Icons.build_circle_outlined,
                    () => setPage('Running Jobs'),
                  ),
                  menuButton(
                    'Completed Jobs',
                    Icons.task_alt,
                    () => setPage('Completed Jobs'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'RECENT JOBS',
                    style: TextStyle(
                      color: gold,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setPage('All Jobs'),
                    child: const Text(
                      'View All',
                      style: TextStyle(color: gold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (jobs.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(25),
                    child: Text(
                      'No maintenance jobs yet.',
                      style: TextStyle(color: Colors.white60),
                    ),
                  ),
                )
              else
                ...jobs.take(4).map(jobCard),
            ],
          ),
        );
      },
    );
  }

  Widget jobCard(Job job) {
    return Card(
      color: const Color(0xFF172638),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(color: gold.withOpacity(0.20)),
      ),
      child: ListTile(
        onTap: () => openJob(job),
        leading: CircleAvatar(
          backgroundColor: gold.withOpacity(0.15),
          child: const Icon(Icons.build, color: gold),
        ),
        title: Text(
          job.equipment,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          '${job.location} • ${job.priority}',
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 9,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: statusColor(job.status).withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            job.status,
            style: TextStyle(
              color: statusColor(job.status),
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> openJob(Job job) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JobDetailsPage(
          job: job,
          onUpdate: loadJobs,
        ),
      ),
    );

    await loadJobs();
  }

  Widget jobList() {
    final list = visibleJobs;

    if (loading) {
      return const Center(
        child: CircularProgressIndicator(color: gold),
      );
    }

    if (list.isEmpty) {
      return const Center(
        child: Text(
          'No jobs found.',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return RefreshIndicator(
      color: gold,
      onRefresh: loadJobs,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: list.length,
        itemBuilder: (context, index) => jobCard(list[index]),
      ),
    );
  }

  Widget featurePreview(String title, IconData icon, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: gold, size: 60),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                color: gold,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  Widget pageBody() {
    switch (currentPage) {
      case 'Home':
        return dashboard();

      case 'All Jobs':
      case 'Pending Jobs':
      case 'Running Jobs':
      case 'Completed Jobs':
        return jobList();

      case 'Monthly Reports':
        return featurePreview(
          'Monthly Reports',
          Icons.bar_chart,
          'Monthly report section will be available here.',
        );

      case 'Team Chat':
        return featurePreview(
          'Team Chat',
          Icons.chat,
          'Team communication section will be available here.',
        );

      case 'My Profile':
        return featurePreview(
          'My Profile',
          Icons.person,
          'Logged in as ${widget.username}\nRole: ${widget.role}',
        );

      default:
        return dashboard();
    }
  }

  Widget drawerTile(
    String title,
    IconData icon, {
    bool adminOnly = false,
  }) {
    if (adminOnly && !isAdmin) {
      return const SizedBox.shrink();
    }

    return ListTile(
      leading: Icon(icon, color: gold),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white),
      ),
      selected: currentPage == title,
      selectedTileColor: gold.withOpacity(0.12),
      onTap: () => drawerItem(title),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: confirmExit,
      child: Scaffold(
        backgroundColor: ink,
        appBar: AppBar(
          backgroundColor: const Color(0xFF101C2A),
          automaticallyImplyLeading: true,
          title: Text(
            currentPage == 'Home'
                ? 'QUICK FIX ENGINEERING'
                : currentPage,
            style: const TextStyle(
              color: gold,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              onPressed: loadJobs,
              icon: const Icon(Icons.refresh, color: gold),
            ),
          ],
        ),
        drawer: Drawer(
          backgroundColor: const Color(0xFF101C2A),
          child: SafeArea(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: Color(0xFF172638),
                  ),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/quick_fix_logo.png',
                        height: 75,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.engineering,
                          color: gold,
                          size: 65,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'QUICK FIX ENGINEERING',
                        style: TextStyle(
                          color: gold,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${widget.username} • ${widget.role}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      drawerTile('Home', Icons.home),
                      drawerTile('New Complaint', Icons.add_circle),
                      drawerTile('All Jobs', Icons.assignment),
                      drawerTile('Pending Jobs', Icons.pending_actions),
                      drawerTile('Running Jobs', Icons.engineering),
                      drawerTile('Completed Jobs', Icons.task_alt),
                      const Divider(color: Colors.white24),
                      drawerTile('Monthly Reports', Icons.bar_chart),
                      drawerTile('Team Chat', Icons.chat),
                      drawerTile('My Profile', Icons.person),
                      drawerTile(
                        'User Management',
                        Icons.manage_accounts,
                        adminOnly: true,
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white24),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.redAccent),
                  title: const Text(
                    'Logout',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  onTap: logout,
                ),
              ],
            ),
          ),
        ),
        body: loading && currentPage != 'Home'
            ? const Center(
                child: CircularProgressIndicator(color: gold),
              )
            : pageBody(),
        floatingActionButton: currentPage == 'Home'
            ? FloatingActionButton.extended(
                onPressed: addJob,
                backgroundColor: gold,
                foregroundColor: ink,
                icon: const Icon(Icons.add),
                label: const Text(
                  'New Complaint',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              )
            : null,
      ),
    );
  }
}

// ================= USER MANAGEMENT PAGE =================

class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key});

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  List<UserAccount> users = [];
  bool loading = true;

  final List<String> availableRoles = [
    'Admin',
    'Mechanical Fitter',
    'Supervisor',
    'Assistant Supervisor',
    'Technician',
  ];

  @override
  void initState() {
    super.initState();
    loadUsers();
  }

  Future<void> loadUsers() async {
    try {
      final result = await UserStorage.load();
      if (!mounted) return;
      setState(() {
        users = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('User loading error: $e')),
      );
    }
  }

  Future<void> saveUsers() async {
    await UserStorage.save(users);
    if (mounted) setState(() {});
  }

  int get activeAdminCount {
    return users
        .where((u) => u.role == 'Admin' && u.isActive)
        .length;
  }

  Future<void> showUserDialog({UserAccount? existing}) async {
    final usernameController = TextEditingController(
      text: existing?.username ?? '',
    );
    final passwordController = TextEditingController(
      text: existing?.password ?? '',
    );

    String selectedRole = existing?.role ?? 'Technician';
    bool active = existing?.isActive ?? true;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return AlertDialog(
              backgroundColor: paper,
              title: Text(
                existing == null ? 'Add New User' : 'Edit User',
                style: const TextStyle(
                  color: Color(0xFF172638),
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: usernameController,
                      enabled: existing == null,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        prefixIcon: Icon(Icons.person),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedRole,
                      decoration: const InputDecoration(
                        labelText: 'User Role',
                        prefixIcon: Icon(Icons.badge),
                        border: OutlineInputBorder(),
                      ),
                      items: availableRoles.map((role) {
                        return DropdownMenuItem(
                          value: role,
                          child: Text(role),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          dialogSetState(() => selectedRole = value);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active User'),
                      value: active,
                      activeColor: Colors.green,
                      onChanged: (value) {
                        dialogSetState(() => active = value);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF172638),
                    foregroundColor: gold,
                  ),
                  onPressed: () async {
                    final username = usernameController.text.trim();
                    final password = passwordController.text.trim();

                    if (username.isEmpty || password.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Username and password required'),
                        ),
                      );
                      return;
                    }

                    if (existing == null &&
                        users.any((u) =>
                            u.username.toLowerCase() ==
                            username.toLowerCase())) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Username already exists'),
                        ),
                      );
                      return;
                    }

                    if (existing == null && users.length >= 10) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Maximum 10 users allowed'),
                        ),
                      );
                      return;
                    }

                    if (existing != null &&
                        existing.role == 'Admin' &&
                        existing.isActive &&
                        (!active || selectedRole != 'Admin') &&
                        activeAdminCount <= 1) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'At least one active Admin must remain',
                          ),
                        ),
                      );
                      return;
                    }

                    final updatedUser = UserAccount(
                      username: username,
                      password: password,
                      role: selectedRole,
                      isActive: active,
                    );

                    if (existing == null) {
                      users.add(updatedUser);
                    } else {
                      final index = users.indexOf(existing);
                      if (index >= 0) {
                        users[index] = updatedUser;
                      }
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
    if (user.role == 'Admin' &&
        user.isActive &&
        activeAdminCount <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot delete the last active Admin'),
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: paper,
        title: const Text('Delete User'),
        content: Text('Delete ${user.username}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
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

  Future<void> toggleUser(UserAccount user, bool value) async {
    if (user.role == 'Admin' && user.isActive && !value &&
        activeAdminCount <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('At least one active Admin must remain'),
        ),
      );
      return;
    }

    final index = users.indexOf(user);
    if (index < 0) return;

    users[index] = UserAccount(
      username: user.username,
      password: user.password,
      role: user.role,
      isActive: value,
    );

    await saveUsers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ink,
      appBar: AppBar(
        backgroundColor: const Color(0xFF101C2A),
        title: const Text(
          'USER MANAGEMENT',
          style: TextStyle(
            color: gold,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showUserDialog(),
        backgroundColor: gold,
        foregroundColor: ink,
        icon: const Icon(Icons.person_add),
        label: const Text('Add User'),
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(color: gold),
            )
          : Column(
              children: [
                Container(
                  margin: const EdgeInsets.all(14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF172638),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: gold.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.groups, color: gold, size: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TEAM MEMBERS',
                              style: TextStyle(
                                color: gold,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${users.length} / 10 Users',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${users.where((u) => u.isActive).length} Active',
                        style: const TextStyle(
                          color: Colors.greenAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: users.isEmpty
                      ? const Center(
                          child: Text(
                            'No users found',
                            style: TextStyle(color: Colors.white70),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 90),
                          itemCount: users.length,
                          itemBuilder: (context, index) {
                            final user = users[index];

                            return Card(
                              color: const Color(0xFF172638),
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: gold.withOpacity(0.15),
                                  child: const Icon(
                                    Icons.person,
                                    color: gold,
                                  ),
                                ),
                                title: Text(
                                  user.username,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  '${user.role} • ${user.isActive ? 'Active' : 'Inactive'}',
                                  style: TextStyle(
                                    color: user.isActive
                                        ? Colors.greenAccent
                                        : Colors.redAccent,
                                    fontSize: 12,
                                  ),
                                ),
                                trailing: PopupMenuButton<String>(
                                  icon: const Icon(
                                    Icons.more_vert,
                                    color: gold,
                                  ),
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      showUserDialog(existing: user);
                                    } else if (value == 'delete') {
                                      deleteUser(user);
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit User'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete User'),
                                    ),
                                  ],
                                ),
                                onTap: () => toggleUser(user, !user.isActive),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

// ================= NEW COMPLAINT PAGE =================

class NewJobPage extends StatefulWidget {
  final Future<void> Function(Job job) onSave;

  const NewJobPage({
    super.key,
    required this.onSave,
  });

  @override
  State<NewJobPage> createState() => _NewJobPageState();
}

class _NewJobPageState extends State<NewJobPage> {
  final equipmentController = TextEditingController();
  final customLocationController = TextEditingController();
  final problemController = TextEditingController();

  String selectedLocation = 'Filling Station-1';
  String selectedPriority = 'Normal';

  final List<String> locations = [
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

  final List<String> priorities = [
    'Low',
    'Normal',
    'High',
    'Critical',
  ];

  final List<String> beforePhotos = [];
  bool saving = false;

  @override
  void dispose() {
    equipmentController.dispose();
    customLocationController.dispose();
    problemController.dispose();
    super.dispose();
  }

  Future<void> pickBeforePhotos() async {
    try {
      final picker = ImagePicker();
      final images = await picker.pickMultiImage(imageQuality: 75);

      if (images.isEmpty) return;

      for (final image in images) {
        final path = await JobStorage.savePhoto(image);
        beforePhotos.add(path);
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

  Future<void> submitJob() async {
    final equipment = equipmentController.text.trim();
    final problem = problemController.text.trim();

    final location = selectedLocation == 'Other'
        ? customLocationController.text.trim()
        : selectedLocation;

    if (equipment.isEmpty || problem.isEmpty || location.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required fields'),
        ),
      );
      return;
    }

    setState(() => saving = true);

    try {
      final newJob = Job(
        equipment: equipment,
        location: location,
        priority: selectedPriority,
        problem: problem,
        beforePhotos: List<String>.from(beforePhotos),
      );

      await widget.onSave(newJob);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('New complaint submitted successfully'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() => saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Submit error: $e')),
      );
    }
  }

  Widget inputLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          color: gold,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }

  InputDecoration fieldDecoration(
    String hint,
    IconData icon,
  ) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white38),
      prefixIcon: Icon(icon, color: gold),
      filled: true,
      fillColor: const Color(0xFF172638),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: gold.withOpacity(0.3)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: gold.withOpacity(0.3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: gold, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ink,
      appBar: AppBar(
        backgroundColor: const Color(0xFF101C2A),
        title: const Text(
          'NEW COMPLAINT',
          style: TextStyle(
            color: gold,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF172638),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: gold.withOpacity(0.35)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.assignment_add, color: gold, size: 30),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Create Maintenance Job',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                inputLabel('Equipment / Machine Name *'),
                TextField(
                  controller: equipmentController,
                  style: const TextStyle(color: Colors.white),
                  decoration: fieldDecoration(
                    'Enter equipment name',
                    Icons.precision_manufacturing,
                  ),
                ),
                const SizedBox(height: 18),

                inputLabel('Maintenance Location *'),
                DropdownButtonFormField<String>(
                  value: selectedLocation,
                  dropdownColor: const Color(0xFF172638),
                  style: const TextStyle(color: Colors.white),
                  decoration: fieldDecoration(
                    'Select location',
                    Icons.location_on,
                  ),
                  items: locations.map((location) {
                    return DropdownMenuItem(
                      value: location,
                      child: Text(location),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedLocation = value);
                    }
                  },
                ),

                if (selectedLocation == 'Other') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: customLocationController,
                    style: const TextStyle(color: Colors.white),
                    decoration: fieldDecoration(
                      'Enter custom location',
                      Icons.edit_location_alt,
                    ),
                  ),
                ],

                const SizedBox(height: 18),
                inputLabel('Priority *'),
                DropdownButtonFormField<String>(
                  value: selectedPriority,
                  dropdownColor: const Color(0xFF172638),
                  style: const TextStyle(color: Colors.white),
                  decoration: fieldDecoration(
                    'Select priority',
                    Icons.flag,
                  ),
                  items: priorities.map((priority) {
                    return DropdownMenuItem(
                      value: priority,
                      child: Text(priority),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedPriority = value);
                    }
                  },
                ),

                const SizedBox(height: 18),
                inputLabel('Problem Description *'),
                TextField(
                  controller: problemController,
                  maxLines: 5,
                  style: const TextStyle(color: Colors.white),
                  decoration: fieldDecoration(
                    'Describe the maintenance problem',
                    Icons.description,
                  ),
                ),

                const SizedBox(height: 20),
                inputLabel('Before Photos'),
                InkWell(
                  onTap: pickBeforePhotos,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF172638),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: gold.withOpacity(0.4),
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.add_a_photo,
                          color: gold,
                          size: 35,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Tap to add before photos',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),

                if (beforePhotos.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${beforePhotos.length} photo(s) selected',
                    style: const TextStyle(color: Colors.greenAccent),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(beforePhotos.length, (index) {
                      return Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(beforePhotos[index]),
                              width: 85,
                              height: 85,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  beforePhotos.removeAt(index);
                                });
                              },
                              child: const CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.red,
                                child: Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 15,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ],

                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: saving ? null : submitJob,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: ink,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ink,
                            ),
                          )
                        : const Icon(Icons.save),
                    label: Text(
                      saving ? 'Submitting...' : 'SUBMIT COMPLAINT',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 25),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ================= PDF REPORT FUNCTIONS =================

Future<Uint8List> createJobPdf(Job job) async {
  final pdf = pw.Document();

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (context) => [
        pw.Center(
          child: pw.Text(
            'QUICK FIX ENGINEERING',
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.SizedBox(height: 5),
        pw.Center(
          child: pw.Text(
            'MAINTENANCE JOB REPORT',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.SizedBox(height: 20),
        pw.Divider(thickness: 1.5),
        pw.SizedBox(height: 12),

        pdfRow('Equipment / Machine', job.equipment),
        pdfRow('Location', job.location),
        pdfRow('Priority', job.priority),
        pdfRow('Status', job.status),
        pdfRow('Assigned Technician', job.technician),
        pdfRow('Before Photos', '${job.beforePhotos.length} photo(s)'),
        pdfRow('After Photos', '${job.afterPhotos.length} photo(s)'),

        pw.SizedBox(height: 18),
        pw.Text(
          'PROBLEM DESCRIPTION',
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 12,
          ),
        ),
        pw.SizedBox(height: 7),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey),
          ),
          child: pw.Text(job.problem),
        ),

        pw.SizedBox(height: 18),
        pw.Text(
          'WORK DONE / MAINTENANCE DETAILS',
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 12,
          ),
        ),
        pw.SizedBox(height: 7),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey),
          ),
          child: pw.Text(
            job.workDone.isEmpty ? 'Not completed yet' : job.workDone,
          ),
        ),

        pw.SizedBox(height: 35),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              children: [
                pw.Container(width: 130, child: pw.Divider()),
                pw.Text('Prepared By'),
              ],
            ),
            pw.Column(
              children: [
                pw.Container(width: 130, child: pw.Divider()),
                pw.Text('Approved By'),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 20),
        pw.Center(
          child: pw.Text(
            'QUICK FIX ENGINEERING - Maintenance Department',
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey700,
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
    padding: const pw.EdgeInsets.symmetric(vertical: 5),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 145,
          child: pw.Text(
            title,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Text(': '),
        pw.Expanded(child: pw.Text(value)),
      ],
    ),
  );
}

// ================= JOB DETAILS PAGE =================

class JobDetailsPage extends StatefulWidget {
  final Job job;
  final Future<void> Function() onUpdate;

  const JobDetailsPage({
    super.key,
    required this.job,
    required this.onUpdate,
  });

  @override
  State<JobDetailsPage> createState() => _JobDetailsPageState();
}

class _JobDetailsPageState extends State<JobDetailsPage> {
  bool processing = false;

  Job get job => widget.job;

  Color get jobStatusColor {
    switch (job.status) {
      case 'Running':
        return Colors.orange;
      case 'Complete':
        return Colors.green;
      default:
        return Colors.redAccent;
    }
  }

  Future<void> persistCurrentJob() async {
    final storedJobs = await JobStorage.load();

    final index = storedJobs.indexWhere((item) =>
        item.equipment == job.equipment &&
        item.location == job.location &&
        item.problem == job.problem);

    if (index >= 0) {
      storedJobs[index].status = job.status;
      storedJobs[index].technician = job.technician;
      storedJobs[index].workDone = job.workDone;
      storedJobs[index].beforePhotos =
          List<String>.from(job.beforePhotos);
      storedJobs[index].afterPhotos =
          List<String>.from(job.afterPhotos);
    } else {
      storedJobs.insert(0, job);
    }

    await JobStorage.save(storedJobs);
    await widget.onUpdate();
  }

  Future<void> receiveJob() async {
    if (job.status != 'Pending') return;

    setState(() => processing = true);

    try {
      final session = await SessionStorage.load();

      job.status = 'Running';
      job.technician = session.username;

      await persistCurrentJob();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Job received successfully'),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Receive error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => processing = false);
    }
  }

  Future<void> showCompleteDialog() async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: paper,
          title: const Text(
            'Complete Maintenance Job',
            style: TextStyle(
              color: Color(0xFF172638),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: TextField(
            controller: controller,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Work Done Description *',
              hintText: 'Write the maintenance work completed...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (controller.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Work description is required'),
                    ),
                  );
                  return;
                }

                Navigator.pop(
                  dialogContext,
                  controller.text.trim(),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF172638),
                foregroundColor: gold,
              ),
              child: const Text('Complete Job'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (result == null || result.trim().isEmpty) return;

    setState(() => processing = true);

    try {
      job.workDone = result;
      job.status = 'Complete';

      await persistCurrentJob();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Job completed successfully'),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Complete error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => processing = false);
    }
  }

  Future<void> addJobPhotos(bool before) async {
    try {
      final picker = ImagePicker();
      final images = await picker.pickMultiImage(imageQuality: 75);

      if (images.isEmpty) return;

      setState(() => processing = true);

      for (final image in images) {
        final path = await JobStorage.savePhoto(image);

        if (before) {
          job.beforePhotos.add(path);
        } else {
          job.afterPhotos.add(path);
        }
      }

      await persistCurrentJob();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photos saved successfully'),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => processing = false);
    }
  }

  Future<void> previewPdf() async {
    try {
      final Uint8List bytes = await createJobPdf(job);

      await Printing.layoutPdf(
        onLayout: (format) async => bytes,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF preview error: $e')),
        );
      }
    }
  }

  Future<void> savePdf() async {
    try {
      final Uint8List bytes = await createJobPdf(job);

      final directory = await getApplicationDocumentsDirectory();
      final reportDirectory = Directory(
        '${directory.path}/quick_fix_reports',
      );

      if (!await reportDirectory.exists()) {
        await reportDirectory.create(recursive: true);
      }

      final safeName = job.equipment
          .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

      final fileName =
          'QUICK_FIX_${safeName}_${DateTime.now().millisecondsSinceEpoch}.pdf';

      final file = File('${reportDirectory.path}/$fileName');

      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF saved: $fileName'),
        ),
      );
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
      final Uint8List bytes = await createJobPdf(job);

      final safeName = job.equipment
          .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

      await Printing.sharePdf(
        bytes: bytes,
        filename: 'QUICK_FIX_$safeName.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF share error: $e')),
        );
      }
    }
  }

  Widget detailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              title,
              style: const TextStyle(
                color: gold,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(color: Colors.white70),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Not available' : value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 18),
      child: Row(
        children: [
          Icon(icon, color: gold, size: 21),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: gold,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget photoSection(String title, List<String> photos, bool before) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle(
          title,
          Icons.photo_library,
        ),
        if (photos.isEmpty)
          const Text(
            'No photos added',
            style: TextStyle(color: Colors.white54),
          )
        else
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: photos.map((path) {
              return InkWell(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (_) => Dialog(
                      backgroundColor: ink,
                      child: InteractiveViewer(
                        child: Image.file(
                          File(path),
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  );
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: Image.file(
                    File(path),
                    width: 95,
                    height: 95,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 95,
                      height: 95,
                      color: Colors.white12,
                      child: const Icon(
                        Icons.broken_image,
                        color: Colors.white54,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: processing
              ? null
              : () => addJobPhotos(before),
          icon: const Icon(Icons.add_a_photo),
          label: Text(
            before ? 'Add Before Photos' : 'Add After Photos',
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: gold,
            side: const BorderSide(color: gold),
          ),
        ),
      ],
    );
  }

  Widget reportButton(
    String title,
    IconData icon,
    VoidCallback action,
  ) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: processing ? null : action,
        icon: Icon(icon, size: 18),
        label: Text(title),
        style: OutlinedButton.styleFrom(
          foregroundColor: gold,
          side: const BorderSide(color: gold),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ink,
      appBar: AppBar(
        backgroundColor: const Color(0xFF101C2A),
        title: const Text(
          'JOB DETAILS',
          style: TextStyle(
            color: gold,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 750),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: const Color(0xFF172638),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: gold.withOpacity(0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.equipment,
                        style: const TextStyle(
                          color: gold,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: jobStatusColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          job.status,
                          style: TextStyle(
                            color: jobStatusColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                sectionTitle('JOB INFORMATION', Icons.info_outline),
                detailRow('Equipment', job.equipment),
                detailRow('Location', job.location),
                detailRow('Priority', job.priority),
                detailRow('Status', job.status),
                detailRow('Technician', job.technician),

                sectionTitle('PROBLEM DESCRIPTION', Icons.report_problem),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF172638),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    job.problem,
                    style: const TextStyle(
                      color: Colors.white,
                      height: 1.5,
                    ),
                  ),
                ),

                photoSection(
                  'BEFORE PHOTOS',
                  job.beforePhotos,
                  true,
                ),

                photoSection(
                  'AFTER PHOTOS',
                  job.afterPhotos,
                  false,
                ),

                sectionTitle('WORK DONE', Icons.build_circle),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF172638),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    job.workDone.isEmpty
                        ? 'Work not completed yet'
                        : job.workDone,
                    style: const TextStyle(
                      color: Colors.white,
                      height: 1.5,
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                if (job.status == 'Pending')
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: processing ? null : receiveJob,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: ink,
                      ),
                      icon: const Icon(Icons.assignment_turned_in),
                      label: const Text(
                        'RECEIVE THIS JOB',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),

                if (job.status == 'Running')
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed:
                          processing ? null : showCompleteDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.check_circle),
                      label: const Text(
                        'COMPLETE JOB',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),

                if (processing) ...[
                  const SizedBox(height: 12),
                  const Center(
                    child: CircularProgressIndicator(color: gold),
                  ),
                ],

                sectionTitle('JOB REPORT', Icons.picture_as_pdf),
                Row(
                  children: [
                    reportButton(
                      'Preview',
                      Icons.preview,
                      previewPdf,
                    ),
                    const SizedBox(width: 8),
                    reportButton(
                      'Save PDF',
                      Icons.save_alt,
                      savePdf,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: processing ? null : sharePdf,
                    icon: const Icon(Icons.share),
                    label: const Text('SHARE PDF REPORT'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: gold,
                      side: const BorderSide(color: gold),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

