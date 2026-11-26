import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'core/db_connection.dart';
import 'models/student.dart';
import 'models/subject.dart';
import 'models/schedule.dart';
import 'viewmodels/student_viewmodel.dart';
import 'viewmodels/enrollment_viewmodel.dart';
import 'repositories/subject_repository.dart';
import 'repositories/schedule_repository.dart';
import 'repositories/enrollment_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.initialRoute = StudentListScreen.routeName});
  final String initialRoute;

  Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    if (settings.name != StudentDetailsScreen.routeName) return null;
    final arguments = settings.arguments;
    if (arguments == null) {
      return MaterialPageRoute<void>(
        settings: const RouteSettings(name: StudentListScreen.routeName),
        builder: (_) => const StudentListScreen(),
      );
    }
    if (arguments is! StudentDetailsRouteArguments) {
      throw ArgumentError.value(
        arguments,
        'settings.arguments',
        'Expected StudentDetailsRouteArguments.',
      );
    }
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (context) => StudentDetailsScreen(
        student: arguments.student,
        onStudentSaved: arguments.onStudentSaved,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Student Directory',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
      ),
      initialRoute: initialRoute,
      routes: {
        StudentListScreen.routeName: (context) => const StudentListScreen(),
        AddStudentScreen.routeName: (context) => const AddStudentScreen(),
      },
      onGenerateRoute: _onGenerateRoute,
    );
  }
}

class StudentDetailsRouteArguments {
  const StudentDetailsRouteArguments({
    required this.student,
    required this.onStudentSaved,
  });
  final Student student;
  final Future<bool> Function(String, Student) onStudentSaved;
}

// ----------------------------- StudentListScreen -----------------------------

class StudentListScreen extends StatefulWidget {
  const StudentListScreen({super.key});
  static const routeName = '/student-list';

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  late final StudentViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = StudentViewModel();
    _viewModel.addListener(() {
      if (mounted) setState(() {});
    });
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final ok = await DbConnection.instance.testConnection();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Database connection failed.')),
      );
    }
    await _viewModel.loadStudents();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _toggleFavorite(Student student) {
    _viewModel.toggleFavorite(student);
    final isFavorite = _viewModel.isFavorite(student);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavorite
              ? 'Added ${student.name} to favorites.'
              : 'Removed ${student.name} from favorites.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _deleteStudent(Student student) async {
    final ok = await _viewModel.deleteStudent(student);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '${student.name} removed.'
              : (_viewModel.error ?? 'Could not delete student.'),
        ),
      ),
    );
  }

  void _openStudentDetails(Student student) {
    Navigator.of(context).pushNamed<void>(
      StudentDetailsScreen.routeName,
      arguments: StudentDetailsRouteArguments(
        student: student,
        onStudentSaved: _viewModel.updateStudent,
      ),
    );
  }

  Future<void> _openAddStudent() async {
    await Navigator.of(context).pushNamed<void>(AddStudentScreen.routeName);
    if (!mounted) return;
    await _viewModel.loadStudents();
  }

  Widget _buildDirectoryContent() {
    if (_viewModel.error != null && _viewModel.students.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40),
              const SizedBox(height: 12),
              Text(_viewModel.error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _viewModel.loadStudents,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_viewModel.isLoading) {
      return const _LoadingStudentState();
    }
    if (_viewModel.students.isEmpty) {
      return const _EmptyStudentState();
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _viewModel.students.length,
          itemBuilder: (context, index) {
            final student = _viewModel.students[index];
            return Padding(
              key: ValueKey(student.studentId),
              padding: const EdgeInsets.only(bottom: 14),
              child: StudentCard(
                student: student,
                isFavorite: _viewModel.isFavorite(student),
                onFavoritePressed: () => _toggleFavorite(student),
                onDeletePressed: () => _deleteStudent(student),
                onTap: () => _openStudentDetails(student),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Student Directory',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: 'Manage Subjects',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const SubjectManagementScreen(),
              ),
            ),
            icon: const Icon(Icons.book_outlined),
          ),
          IconButton(
            tooltip: 'Manage Schedules',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ScheduleManagementScreen(),
              ),
            ),
            icon: const Icon(Icons.calendar_month_outlined),
          ),
          IconButton(
            tooltip: 'Add Student',
            onPressed: _openAddStudent,
            icon: const Icon(Icons.person_add_alt_1_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: Text(
                '${_viewModel.students.length} Students',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
      body: _buildDirectoryContent(),
    );
  }
}

// ----------------------------- AddStudentScreen -----------------------------

class AddStudentScreen extends StatefulWidget {
  const AddStudentScreen({super.key});
  static const routeName = '/add-student';

  @override
  State<AddStudentScreen> createState() => _AddStudentScreenState();
}

class _AddStudentScreenState extends State<AddStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _studentIdController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _courseController = TextEditingController();
  final _yearLevelController = TextEditingController();
  final _emailController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _studentIdController.dispose();
    _fullNameController.dispose();
    _courseController.dispose();
    _yearLevelController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value) =>
      (value == null || value.trim().isEmpty)
      ? 'This field is required.'
      : null;

  String? _validateEmail(String? value) {
    if (_validateRequired(value) != null) return 'This field is required.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value!.trim())) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _validateYearLevel(String? value) {
    if (_validateRequired(value) != null) return 'This field is required.';
    if (!RegExp(
      r'^(1st|2nd|3rd|4th|5th|6th)\s+year$',
      caseSensitive: false,
    ).hasMatch(value!.trim())) {
      return 'Enter a year level from 1st Year to 6th Year.';
    }
    return null;
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required String key,
    required FormFieldValidator<String> validator,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        key: ValueKey(key),
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: validator,
      ),
    );
  }

  Future<void> _enrollStudent() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    final student = Student(
      image: null,
      studentId: _studentIdController.text.trim(),
      name: _fullNameController.text.trim(),
      course: _courseController.text.trim(),
      yearLevel: _yearLevelController.text.trim(),
      email: _emailController.text.trim(),
      isActive: true,
      age: 0,
      hobby: 'Not provided',
      favoriteSubject: 'Not provided',
    );

    final viewModel = StudentViewModel();
    final ok = await viewModel.addStudent(student);
    viewModel.dispose();

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(viewModel.error ?? 'Could not add student.')),
      );
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Student')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Student enrollment',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Enter the student’s information below.',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 24),
                  _buildField(
                    label: 'Student ID',
                    controller: _studentIdController,
                    key: 'enrollment-student-id',
                    validator: _validateRequired,
                  ),
                  _buildField(
                    label: 'Full Name',
                    controller: _fullNameController,
                    key: 'enrollment-full-name',
                    validator: _validateRequired,
                    textCapitalization: TextCapitalization.words,
                  ),
                  _buildField(
                    label: 'Course',
                    controller: _courseController,
                    key: 'enrollment-course',
                    validator: _validateRequired,
                    textCapitalization: TextCapitalization.words,
                  ),
                  _buildField(
                    label: 'Year Level',
                    controller: _yearLevelController,
                    key: 'enrollment-year-level',
                    validator: _validateYearLevel,
                    textCapitalization: TextCapitalization.words,
                  ),
                  _buildField(
                    label: 'Email Address',
                    controller: _emailController,
                    key: 'enrollment-email',
                    validator: _validateEmail,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 4),
                  FilledButton.icon(
                    onPressed: _isSubmitting ? null : _enrollStudent,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.person_add_alt_1),
                    label: const Text('Enroll Student'),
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

// ----------------------------- StudentAvatar -----------------------------

class StudentAvatar extends StatelessWidget {
  const StudentAvatar({
    super.key,
    required this.image,
    required this.name,
    required this.size,
  });
  final String? image;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().substring(0, 1).toUpperCase();
    final fallback = Container(
      width: size,
      height: size,
      color: Colors.indigo.shade100,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.w600,
          color: Colors.indigo.shade700,
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: image == null || image!.isEmpty
          ? fallback
          : Image.asset(
              image!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

// ----------------------------- StudentCard -----------------------------

class StudentCard extends StatelessWidget {
  const StudentCard({
    super.key,
    required this.student,
    required this.isFavorite,
    required this.onFavoritePressed,
    required this.onDeletePressed,
    required this.onTap,
  });
  final Student student;
  final bool isFavorite;
  final VoidCallback onFavoritePressed;
  final VoidCallback onDeletePressed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Card(
        color: Colors.white,
        elevation: 1,
        shadowColor: Colors.black12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StudentAvatar(
                    image: student.image,
                    name: student.name,
                    size: 75,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.name,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          student.course,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          student.yearLevel,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.indigo.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: student.isActive
                                ? Colors.green.shade50
                                : Colors.red.shade50,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                student.isActive
                                    ? Icons.check_circle
                                    : Icons.cancel,
                                size: 14,
                                color: student.isActive
                                    ? Colors.green.shade700
                                    : Colors.red.shade700,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                student.isActive ? 'Active' : 'Inactive',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: student.isActive
                                      ? Colors.green.shade700
                                      : Colors.red.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(height: 1, color: Colors.grey.shade200),
              const SizedBox(height: 14),
              if (isFavorite)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.pink.shade50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star, size: 15, color: Colors.pink.shade700),
                        const SizedBox(width: 5),
                        Text(
                          'Favorite student',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.pink.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Column(
                children: [
                  _StudentDetail(label: 'Age', value: '${student.age}'),
                  _StudentDetail(label: 'Hobby', value: student.hobby),
                  _StudentDetail(label: 'Student ID', value: student.studentId),
                  _StudentDetail(label: 'Email', value: student.email),
                  _StudentDetail(
                    label: 'Favorite Subject',
                    value: student.favoriteSubject,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: onFavoritePressed,
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                    ),
                    label: Text(isFavorite ? 'Favorited' : 'Favorite'),
                  ),
                  TextButton.icon(
                    onPressed: onDeletePressed,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------- StudentDetailsScreen -----------------------------

class StudentDetailsScreen extends StatefulWidget {
  const StudentDetailsScreen({
    super.key,
    required this.student,
    required this.onStudentSaved,
  });
  static const routeName = '/student-details';
  final Student student;
  final Future<bool> Function(String, Student) onStudentSaved;

  @override
  State<StudentDetailsScreen> createState() => _StudentDetailsScreenState();
}

class _StudentDetailsScreenState extends State<StudentDetailsScreen> {
  late Student _student;

  @override
  void initState() {
    super.initState();
    _student = widget.student;
  }

  Future<void> _editStudent() async {
    final updatedStudent = await showDialog<Student>(
      context: context,
      builder: (context) => _StudentEditDialog(student: _student),
    );
    if (!mounted || updatedStudent == null) return;
    final wasSaved = await widget.onStudentSaved(
      _student.studentId,
      updatedStudent,
    );
    if (!mounted || !wasSaved) return;
    setState(() {
      _student = updatedStudent;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Details'),
        actions: [
          TextButton.icon(
            onPressed: _editStudent,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Card(
              color: Colors.white,
              elevation: 1,
              shadowColor: Colors.black12,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StudentAvatar(
                          image: _student.image,
                          name: _student.name,
                          size: 88,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            _student.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Divider(height: 1, color: Colors.grey.shade200),
                    const SizedBox(height: 16),
                    _StudentDetail(
                      label: 'Student ID',
                      value: _student.studentId,
                    ),
                    _StudentDetail(label: 'Course', value: _student.course),
                    _StudentDetail(
                      label: 'Year Level',
                      value: _student.yearLevel,
                    ),
                    _StudentDetail(
                      label: 'Status',
                      value: _student.isActive ? 'Active' : 'Inactive',
                    ),
                    _StudentDetail(
                      label: 'Age',
                      value: _student.age > 0
                          ? '${_student.age}'
                          : 'Not provided',
                    ),
                    _StudentDetail(label: 'Hobby', value: _student.hobby),
                    _StudentDetail(label: 'Email', value: _student.email),
                    _StudentDetail(
                      label: 'Favorite Subject',
                      value: _student.favoriteSubject,
                    ),

                    const SizedBox(height: 10),
                    _EnrollmentSection(student: _student),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------------- _EnrollmentSection -----------------------------

class _EnrollmentSection extends StatefulWidget {
  final Student student;
  const _EnrollmentSection({required this.student});
  @override
  State<_EnrollmentSection> createState() => _EnrollmentSectionState();
}

class _EnrollmentSectionState extends State<_EnrollmentSection> {
  late final EnrollmentViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = EnrollmentViewModel();
    _vm.addListener(() {
      if (mounted) setState(() {});
    });
    if (widget.student.id != null) _vm.loadData(widget.student.id!);
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_vm.isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 10),
        const Text(
          'Enrolled Subjects',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (_vm.enrollments.isEmpty)
          const Text(
            'Not enrolled in any subjects yet.',
            style: TextStyle(color: Colors.grey),
          ),
        ..._vm.enrollments.map((e) {
          final sub = _vm.subjects.firstWhere(
            (s) => s.id == e.subjectId,
            orElse: () => const Subject(code: '', name: 'Unknown', units: 0),
          );
          final sched = _vm.getSchedule(e.scheduleId);
          final grade = _vm.getGrade(e.id!);

          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(
                sub.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${sched?.dayOfWeek ?? ''} ${sched?.startTime ?? ''} | ${sched?.room ?? ''}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => _showGradeDialog(e.id!, grade?.score),
                    child: Text(
                      grade != null
                          ? 'Grade: ${grade.score.toStringAsFixed(2)}'
                          : 'Add Grade',
                      style: TextStyle(
                        color: grade != null
                            ? Colors.green.shade700
                            : Colors.indigo,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.cancel, color: Colors.red, size: 20),
                    tooltip: 'Drop Subject',
                    onPressed: () =>
                        _vm.dropEnrollment(e.id!, widget.student.id!),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Enroll in Subject'),
          onPressed: () => _showEnrollDialog(),
        ),
      ],
    );
  }

  void _showEnrollDialog() {
    int? selectedSubjectId;
    int? selectedScheduleId;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Enroll in Subject'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: _vm.subjects
                      .map(
                        (s) =>
                            DropdownMenuItem(value: s.id, child: Text(s.name)),
                      )
                      .toList(),
                  onChanged: (val) {
                    setDialogState(() {
                      selectedSubjectId = val;
                      selectedScheduleId = null;
                    });
                  },
                ),
                const SizedBox(height: 10),
                FutureBuilder<List<Schedule>>(
                  future: selectedSubjectId == null
                      ? Future.value([])
                      : EnrollmentRepository().fetchSchedulesForSubject(
                          selectedSubjectId!,
                        ),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const SizedBox();
                    final schedules = snapshot.data!;
                    return DropdownButtonFormField<int>(
                      decoration: const InputDecoration(labelText: 'Schedule'),
                      items: schedules
                          .map(
                            (s) => DropdownMenuItem(
                              value: s.id,
                              child: Text(
                                '${s.dayOfWeek} ${s.startTime} (${s.room})',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        setDialogState(() => selectedScheduleId = val);
                      },
                    );
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed:
                    (selectedSubjectId == null || selectedScheduleId == null)
                    ? null
                    : () async {
                        final err = await _vm.enrollStudent(
                          widget.student.id!,
                          selectedSubjectId!,
                          selectedScheduleId!,
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          if (err != null) {
                            ScaffoldMessenger.of(
                              ctx,
                            ).showSnackBar(SnackBar(content: Text(err)));
                          }
                        }
                      },
                child: const Text('Enroll'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showGradeDialog(int enrollmentId, double? currentScore) {
    // If the existing grade is > 5.0, we treat it as null/empty for the dropdown
    final safeScore =
        (currentScore != null && currentScore >= 1.0 && currentScore <= 5.0)
        ? currentScore.toStringAsFixed(2)
        : null;

    String? selectedGrade = safeScore;
    final customGradeCtrl = TextEditingController(text: safeScore ?? '');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Assign College Grade'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedGrade,
                  decoration: const InputDecoration(labelText: 'Select Grade'),
                  items:
                      [
                            '1.0',
                            '1.25',
                            '1.5',
                            '1.75',
                            '2.0',
                            '2.25',
                            '2.5',
                            '2.75',
                            '3.0',
                            '4.0',
                            '5.0',
                          ]
                          .map(
                            (g) => DropdownMenuItem(value: g, child: Text(g)),
                          )
                          .toList(),
                  onChanged: (val) {
                    setDialogState(() {
                      selectedGrade = val;
                      customGradeCtrl.text = val ?? '';
                    });
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'OR type a custom grade (1.0 to 5.0)',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: customGradeCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Custom Grade',
                    hintText: 'e.g., 1.5',
                  ),
                  onChanged: (val) {
                    // If they type manually, clear the dropdown
                    if (val != selectedGrade) {
                      setDialogState(() => selectedGrade = null);
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final score = double.tryParse(customGradeCtrl.text);

                  // Strict validation for 1.0 to 5.0
                  if (score == null || score < 1.0 || score > 5.0) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Invalid Grade! Must be between 1.0 and 5.0.',
                        ),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  await _vm.saveGrade(enrollmentId, score, widget.student.id!);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ----------------------------- SubjectManagementScreen -----------------------------

class SubjectManagementScreen extends StatefulWidget {
  const SubjectManagementScreen({super.key});
  @override
  State<SubjectManagementScreen> createState() =>
      _SubjectManagementScreenState();
}

class _SubjectManagementScreenState extends State<SubjectManagementScreen> {
  List<Subject> _subjects = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _subjects = await SubjectRepository().fetchAll();
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Subject Management')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Subject'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _subjects.isEmpty
          ? const Center(child: Text('No subjects found.'))
          : ListView.builder(
              itemCount: _subjects.length,
              itemBuilder: (context, index) {
                final s = _subjects[index];
                return ListTile(
                  leading: CircleAvatar(
                    child: Text(
                      s.code.isNotEmpty ? s.code.substring(0, 1) : '?',
                    ),
                  ),
                  title: Text(s.name),
                  subtitle: Text('${s.code} • ${s.units} Units'),
                );
              },
            ),
    );
  }

  void _showAddDialog() {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final unitsCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Subject'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'Subject Code'),
            ),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Subject Name'),
            ),
            TextField(
              controller: unitsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Units'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final subject = Subject(
                code: codeCtrl.text.trim(),
                name: nameCtrl.text.trim(),
                units: int.tryParse(unitsCtrl.text) ?? 3,
              );
              await SubjectRepository().insert(subject);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                _load();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

// ----------------------------- ScheduleManagementScreen -----------------------------

class ScheduleManagementScreen extends StatefulWidget {
  const ScheduleManagementScreen({super.key});
  @override
  State<ScheduleManagementScreen> createState() =>
      _ScheduleManagementScreenState();
}

class _ScheduleManagementScreenState extends State<ScheduleManagementScreen> {
  List<Schedule> _schedules = [];
  List<Subject> _subjects = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _subjects = await SubjectRepository().fetchAll();
      _schedules = await ScheduleRepository().fetchAll();
    } catch (e) {
      debugPrint('Error loading schedules: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Schedule Management')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _subjects.isEmpty ? null : () => _showAddDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Schedule'),
        tooltip: _subjects.isEmpty ? 'Add a subject first' : 'Add Schedule',
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _schedules.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.schedule, size: 60, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    'No schedules created yet.',
                    style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _schedules.length,
              itemBuilder: (context, index) {
                final s = _schedules[index];
                final subject = _subjects.firstWhere(
                  (sub) => sub.id == s.subjectId,
                  orElse: () => const Subject(
                    code: '',
                    name: 'Unknown Subject',
                    units: 0,
                  ),
                );
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.indigo.shade100,
                      child: Icon(
                        Icons.calendar_today,
                        color: Colors.indigo.shade700,
                      ),
                    ),
                    title: Text(
                      '${subject.code} - ${subject.name}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${s.dayOfWeek} | ${s.startTime} - ${s.endTime}\nRoom: ${s.room} | Capacity: ${s.slotCapacity}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
    );
  }

  void _showAddDialog() {
    int? selectedSubjectId;
    String selectedDay = 'Monday';
    final startCtrl = TextEditingController();
    final endCtrl = TextEditingController();
    final roomCtrl = TextEditingController();
    final capCtrl = TextEditingController(text: '30');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Add Schedule'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: _subjects
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text('${s.code} - ${s.name}'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) =>
                        setDialogState(() => selectedSubjectId = val),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedDay,
                    decoration: const InputDecoration(labelText: 'Day of Week'),
                    items:
                        [
                              'Monday',
                              'Tuesday',
                              'Wednesday',
                              'Thursday',
                              'Friday',
                              'Saturday',
                              'Sunday',
                            ]
                            .map(
                              (d) => DropdownMenuItem(value: d, child: Text(d)),
                            )
                            .toList(),
                    onChanged: (val) =>
                        setDialogState(() => selectedDay = val!),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: startCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Start Time',
                            hintText: 'e.g., 08:00',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: endCtrl,
                          decoration: const InputDecoration(
                            labelText: 'End Time',
                            hintText: 'e.g., 10:00',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: roomCtrl,
                    decoration: const InputDecoration(labelText: 'Room'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: capCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Slot Capacity',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: selectedSubjectId == null
                    ? null
                    : () async {
                        if (startCtrl.text.isEmpty ||
                            endCtrl.text.isEmpty ||
                            roomCtrl.text.isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('Please fill in all fields.'),
                            ),
                          );
                          return;
                        }
                        final schedule = Schedule(
                          subjectId: selectedSubjectId!,
                          dayOfWeek: selectedDay,
                          startTime: startCtrl.text.trim(),
                          endTime: endCtrl.text.trim(),
                          room: roomCtrl.text.trim(),
                          slotCapacity: int.tryParse(capCtrl.text) ?? 30,
                        );
                        await ScheduleRepository().insert(schedule);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          _load();
                        }
                      },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ----------------------------- _StudentEditDialog -----------------------------

class _StudentEditDialog extends StatefulWidget {
  const _StudentEditDialog({required this.student});
  final Student student;

  @override
  State<_StudentEditDialog> createState() => _StudentEditDialogState();
}

class _StudentEditDialogState extends State<_StudentEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _studentIdController;
  late final TextEditingController _courseController;
  late final TextEditingController _yearLevelController;
  late final TextEditingController _ageController;
  late final TextEditingController _hobbyController;
  late final TextEditingController _emailController;
  late final TextEditingController _favoriteSubjectController;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    final student = widget.student;
    _nameController = TextEditingController(text: student.name);
    _studentIdController = TextEditingController(text: student.studentId);
    _courseController = TextEditingController(text: student.course);
    _yearLevelController = TextEditingController(text: student.yearLevel);
    _ageController = TextEditingController(
      text: student.age > 0 ? '${student.age}' : '',
    );
    _hobbyController = TextEditingController(text: student.hobby);
    _emailController = TextEditingController(text: student.email);
    _favoriteSubjectController = TextEditingController(
      text: student.favoriteSubject,
    );
    _isActive = student.isActive;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _studentIdController.dispose();
    _courseController.dispose();
    _yearLevelController.dispose();
    _ageController.dispose();
    _hobbyController.dispose();
    _emailController.dispose();
    _favoriteSubjectController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value) =>
      (value == null || value.trim().isEmpty)
      ? 'This field is required.'
      : null;

  String? _validateAge(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final age = int.tryParse(value.trim());
    if (age == null || age < 1) return 'Enter a valid age.';
    return null;
  }

  Widget _buildTextField({
    required String key,
    required String label,
    required TextEditingController controller,
    TextInputType? keyboardType,
    FormFieldValidator<String>? validator,
  }) {
    return TextFormField(
      key: ValueKey(key),
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label),
      validator: validator ?? _validateRequired,
    );
  }

  void _saveStudent() {
    if (!_formKey.currentState!.validate()) return;
    final updatedStudent = Student(
      id: widget.student.id,
      image: widget.student.image,
      name: _nameController.text.trim(),
      studentId: _studentIdController.text.trim(),
      course: _courseController.text.trim(),
      yearLevel: _yearLevelController.text.trim(),
      isActive: _isActive,
      age: int.tryParse(_ageController.text.trim()) ?? 0,
      hobby: _hobbyController.text.trim(),
      email: _emailController.text.trim(),
      favoriteSubject: _favoriteSubjectController.text.trim(),
    );
    Navigator.of(context).pop(updatedStudent);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Edit Student'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTextField(
              key: 'student-name',
              label: 'Name',
              controller: _nameController,
            ),
            _buildTextField(
              key: 'student-id',
              label: 'Student ID',
              controller: _studentIdController,
            ),
            _buildTextField(
              key: 'student-course',
              label: 'Course',
              controller: _courseController,
            ),
            _buildTextField(
              key: 'student-year-level',
              label: 'Year Level',
              controller: _yearLevelController,
            ),
            _buildTextField(
              key: 'student-age',
              label: 'Age',
              controller: _ageController,
              keyboardType: TextInputType.number,
              validator: _validateAge,
            ),
            _buildTextField(
              key: 'student-hobby',
              label: 'Hobby',
              controller: _hobbyController,
            ),
            _buildTextField(
              key: 'student-email',
              label: 'Email',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
            ),
            _buildTextField(
              key: 'student-favorite-subject',
              label: 'Favorite Subject',
              controller: _favoriteSubjectController,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active'),
              value: _isActive,
              onChanged: (value) => setState(() => _isActive = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _saveStudent, child: const Text('Save')),
      ],
    );
  }
}

// ----------------------------- _StudentDetail -----------------------------

class _StudentDetail extends StatelessWidget {
  const _StudentDetail({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------- Empty / Loading states -----------------------------

class _EmptyStudentState extends StatelessWidget {
  const _EmptyStudentState();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.people_outline, size: 64, color: Colors.indigo.shade300),
          const SizedBox(height: 16),
          const Text(
            'No students found.',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'There are no students in the directory yet.',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

class _LoadingStudentState extends StatelessWidget {
  const _LoadingStudentState();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Loading students...',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}
