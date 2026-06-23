import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initializeTimeZone();

  const AndroidInitializationSettings androidInit =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings =
      InitializationSettings(android: androidInit);

  await flutterLocalNotificationsPlugin.initialize(
    initSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) async {
      final payload = response.payload;
      if (payload != null && navigatorKey.currentContext != null) {
        showDialog(
          context: navigatorKey.currentContext!,
          builder: (_) => AlertDialog(
            title: const Text('Pengingat'),
            content: Text(payload),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(navigatorKey.currentContext!),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    },
  );

  runApp(const MyApp());
}

void initializeTimeZone() {
  tz.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
}

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'NestList',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const TodoListPage(),
    );
  }
}

class TodoItem {
  String title;
  DateTime? reminderTime;
  bool isDone;

  TodoItem(this.title, {this.reminderTime, this.isDone = false});
}

class TodoListPage extends StatefulWidget {
  const TodoListPage({super.key});

  @override
  _TodoListPageState createState() => _TodoListPageState();
}

class _TodoListPageState extends State<TodoListPage> {
  final List<TodoItem> _todos = [];
  final TextEditingController _controller = TextEditingController();
  int _notificationIdCounter = 0;

  Future<void> _scheduleNotification(String title, DateTime time) async {
    final androidDetails = AndroidNotificationDetails(
      'reminder_channel',
      'Reminder Channel',
      channelDescription: 'ToDo reminders',
      importance: Importance.max,
      priority: Priority.high,
    );

    final notificationDetails = NotificationDetails(android: androidDetails);

    DateTime adjustedTime = time;
    if (time.isBefore(DateTime.now())) {
      adjustedTime = time.add(const Duration(days: 1));
    }

    _notificationIdCounter++;
    await flutterLocalNotificationsPlugin.zonedSchedule(
      _notificationIdCounter,
      'Reminder',
      title,
      tz.TZDateTime.from(adjustedTime, tz.local),
      notificationDetails,
      payload: title,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  void _addTodo(String title, DateTime? reminder) {
    setState(() {
      _todos.add(TodoItem(title, reminderTime: reminder));
    });
    if (reminder != null) {
      _scheduleNotification(title, reminder);
    }
  }

  void _editTodo(int index) {
    _controller.text = _todos[index].title;
    DateTime? selectedTime = _todos[index].reminderTime;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Task'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _controller),
              ElevatedButton(
                onPressed: () async {
                  final picked = await showDateTimePicker();
                  if (picked != null) {
                    setState(() {
                      selectedTime = picked;
                    });
                  }
                },
                child: const Text('Set Reminder'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() {
                  _todos[index].title = _controller.text;
                  _todos[index].reminderTime = selectedTime;
                });
                if (selectedTime != null) {
                  _scheduleNotification(_controller.text, selectedTime!);
                }
                _controller.clear();
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Future<DateTime?> showDateTimePicker() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (date == null) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null) return null;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  void _deleteTodo(int index) {
    setState(() {
      _todos.removeAt(index);
    });
  }

  void _showAddDialog() {
    _controller.clear();
    DateTime? reminder;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('New Task'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _controller),
              ElevatedButton(
                onPressed: () async {
                  final picked = await showDateTimePicker();
                  if (picked != null) {
                    setState(() {
                      reminder = picked;
                    });
                  }
                },
                child: const Text('Set Reminder'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                _addTodo(_controller.text, reminder);
                _controller.clear();
                Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final int totalTodos = _todos.length;
    final int completedTodos = _todos.where((todo) => todo.isDone).length;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'NestList',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color.fromARGB(255, 16, 203, 75),
          ),
        ),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.green),
              child: Text(
                'NestList',
                style: TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.list),
              title: const Text('Semua Tugas'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.info),
              title: const Text('Tentang Aplikasi'),  
              onTap: () {
                Navigator.pop(context);
                showAboutDialog(
                  context: context,
                  applicationName: 'NestList',
                  applicationVersion: '1.0.0',
                  applicationIcon: const Icon(Icons.check_box),
                  children: [
                    const Text('Aplikasi pengingat tugas sederhana dengan notifikasi.'),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10.0),
            child: Text(
              '$completedTodos of $totalTodos list',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: _todos.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/images/logo bps.png',
                          width: 120,
                          height: 120,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Belum ada tugas.',
                          style: TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _todos.length,
                    itemBuilder: (context, index) {
                      final todo = _todos[index];
                      final isDone = todo.isDone;

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: isDone ? Colors.green.shade100 : Colors.white,
                          border: Border.all(
                            color: isDone
                                ? Colors.green
                                : const Color.fromARGB(255, 10, 210, 53),
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: Checkbox(
                            value: isDone,
                            onChanged: (value) {
                              setState(() {
                                todo.isDone = value ?? false;
                              });
                            },
                            activeColor: Colors.green,
                          ),
                          title: Text(
                            todo.title,
                            style: TextStyle(
                              decoration: isDone ? TextDecoration.lineThrough : null,
                              color: isDone ? Colors.green[900] : Colors.black,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: todo.reminderTime != null
                              ? Text(
                                  'Reminder: ${todo.reminderTime}',
                                  style: TextStyle(
                                    color: isDone ? Colors.green[700] : Colors.black54,
                                  ),
                                )
                              : null,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: () => _editTodo(index),
                                icon: Icon(Icons.edit,
                                    color: isDone
                                        ? const Color.fromRGBO(56, 142, 60, 1)
                                        : Colors.black54),
                              ),
                              IconButton(
                                onPressed: () => _deleteTodo(index),
                                icon: Icon(Icons.delete,
                                    color: isDone
                                        ? Colors.green[700]
                                        : Colors.black54),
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
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: const Color.fromARGB(255, 56, 142, 60),
        child: const Icon(Icons.add, color: Colors.deepPurple),
      ),
    );
  }
}