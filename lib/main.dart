import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cross_file/cross_file.dart';
void main() => runApp(const QuickFixApp());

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

  final List<XFile> beforePhotos = [];
  final List<XFile> afterPhotos = [];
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
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();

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
              children: [
              
                Image.asset(
  'assets/quick_fix_logo.png',
  width: 180,
  height: 180,
  fit: BoxFit.contain,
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
                  items: roles.map((role) {
                    return DropdownMenuItem(
                      value: role,
                      child: Text(role),
                    );
                  }).toList(),
                  onChanged: (value) {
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
                    final name = usernameController.text.trim().isEmpty
                        ? 'Team Member'
                        : usernameController.text.trim();

                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => HomePage(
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
  final List<Job> jobs = [];
  final ImagePicker picker = ImagePicker();

  int selectedTab = 0;

  int get pendingCount =>
      jobs.where((job) => job.status != 'Complete').length;

  int get completedCount =>
      jobs.where((job) => job.status == 'Complete').length;

  Future<void> _pickPhotos(
    List<XFile> target,
    StateSetter refresh,
  ) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: gold),
              title: const Text('Take Photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: gold),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      if (source == ImageSource.camera) {
        final photo = await picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
        );
        if (photo != null) {
          target.add(photo);
        }
      } else {
        final photos = await picker.pickMultiImage(
          imageQuality: 80,
        );
        target.addAll(photos);
      }

      refresh(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Photo error: $e')),
      );
    }
  }

  Widget _photoSection(
    String title,
    List<XFile> photos,
    VoidCallback onAdd,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '$title (${photos.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: gold,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Add Photo'),
            ),
          ],
        ),
        if (photos.isEmpty)
          const Text(
            'No photos added.',
            style: TextStyle(color: Colors.black54),
          )
        else
          SizedBox(
            height: 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        File(photos[index].path),
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      right: 2,
                      top: 2,
                      child: InkWell(
                        onTap: () {
                          photos.removeAt(index);
                          setState(() {});
                        },
                        child: const CircleAvatar(
                          radius: 13,
                          backgroundColor: Colors.black87,
                          child: Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _photoViewer(String title, List<XFile> photos) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$title (${photos.length})',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: gold,
          ),
        ),
        const SizedBox(height: 8),
        if (photos.isEmpty)
          const Text('No photos available.')
        else
          SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => Scaffold(
                          appBar: AppBar(),
                          body: Center(
                            child: InteractiveViewer(
                              child: Image.file(
                                File(photos[index].path),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(photos[index].path),
                      width: 120,
                      height: 120,
                      fit: BoxFit.cover,
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _buildDashboard(),
      _buildJobList(
        'Pending Jobs',
        jobs.where((job) => job.status != 'Complete').toList(),
      ),
      _buildJobList(
        'Complete Jobs',
        jobs.where((job) => job.status == 'Complete').toList(),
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
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'Logout') {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LoginPage(),
                  ),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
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
        onDestinationSelected: (value) {
          setState(() => selectedTab = value);
        },
        destinations: const [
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
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: ink,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: gold,
                child: Icon(Icons.engineering, color: ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
          children: [
            Expanded(
              child: _statCard('TOTAL JOBS', jobs.length, Icons.assignment),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard('PENDING', pendingCount, Icons.pending_actions),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _statCard('COMPLETED', completedCount, Icons.check_circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'RUNNING',
                jobs.where((job) => job.status == 'Running').length,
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
          children: [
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
      children: [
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
          '${job.problem}\n${job.created}\n'
          'Before: ${job.beforePhotos.length} | After: ${job.afterPhotos.length}',
          maxLines: 3,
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
    final equipmentController = TextEditingController();
    final locationController = TextEditingController();
    final problemController = TextEditingController();

    final List<XFile> beforePhotos = [];
    String priority = 'Normal';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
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
                  children: [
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
                      items: ['Low', 'Normal', 'High', 'Emergency']
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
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
                    _photoSection(
                      'BEFORE PHOTOS',
                      beforePhotos,
                      () => _pickPhotos(beforePhotos, setSheetState),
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

                        final now = DateTime.now();
                        final jobId =
                            'QF-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${(jobs.length + 1).toString().padLeft(3, '0')}';

                        final job = Job(
                          id: jobId,
                          equipment: equipmentController.text.trim(),
                          location: locationController.text.trim(),
                          priority: priority,
                          problem: problemController.text.trim(),
                          created: now.toLocal().toString().substring(0, 16),
                        );

                        job.beforePhotos.addAll(beforePhotos);

                        setState(() => jobs.add(job));
                        Navigator.pop(sheetContext);
                      },
                      style: FilledButton.styleFrom(backgroundColor: ink),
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
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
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
                  children: [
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
                    const SizedBox(height: 14),
                    _photoViewer('BEFORE PHOTOS', job.beforePhotos),
                    const SizedBox(height: 14),
                    _photoViewer('AFTER PHOTOS', job.afterPhotos),
                    if (job.workDone.isNotEmpty) ...[
                      const Divider(height: 24),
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
                        style: FilledButton.styleFrom(backgroundColor: ink),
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
    final workController = TextEditingController(text: job.workDone);
    final List<XFile> afterPhotos = List<XFile>.from(job.afterPhotos);

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Complete Job'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: workController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Work done details',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _photoSection(
                      'AFTER PHOTOS',
                      afterPhotos,
                      () => _pickPhotos(afterPhotos, setDialogState),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (workController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter work done details.'),
                        ),
                      );
                      return;
                    }
                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('SAVE & COMPLETE'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      setState(() {
        job.workDone = workController.text.trim();
        job.afterPhotos
          ..clear()
          ..addAll(afterPhotos);
        job.status = 'Complete';
      });
      setSheetState(() {});
    }

    workController.dispose();
  }
}
