import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(const YourGymApp());
}

class YourGymApp extends StatelessWidget {
  const YourGymApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YOUR GYM',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF5722),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const GymDashboard(),
    );
  }
}

class Member {
  String id;
  String name;
  String phone;
  String plan;
  double fee;
  DateTime expiryDate;
  bool isPaid;

  Member({
    required this.id,
    required this.name,
    required this.phone,
    required this.plan,
    required this.fee,
    required this.expiryDate,
    this.isPaid = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'plan': plan,
        'fee': fee,
        'expiryDate': expiryDate.toIso8601String(),
        'isPaid': isPaid,
      };

  factory Member.fromJson(Map<String, dynamic> json) => Member(
        id: json['id'],
        name: json['name'],
        phone: json['phone'],
        plan: json['plan'],
        fee: (json['fee'] as num).toDouble(),
        expiryDate: DateTime.parse(json['expiryDate']),
        isPaid: json['isPaid'] ?? true,
      );
}

class GymDashboard extends StatefulWidget {
  const GymDashboard({super.key});

  @override
  State<GymDashboard> createState() => _GymDashboardState();
}

class _GymDashboardState extends State<GymDashboard> {
  List<Member> members = [];
  String gymUpiId = "yourgym@upi"; // Apna UPI ID yahan badal sakte hain

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('gym_members');
    if (data != null) {
      final List decoded = jsonDecode(data);
      setState(() {
        members = decoded.map((e) => Member.fromJson(e)).toList();
      });
    } else {
      // Sample Data shuruat ke liye
      members = [
        Member(
          id: '1',
          name: 'Rahul Verma',
          phone: '919876543210',
          plan: '1 Month',
          fee: 1500,
          expiryDate: DateTime.now().add(const Duration(days: 3)),
          isPaid: false,
        ),
        Member(
          id: '2',
          name: 'Aman Singh',
          phone: '919123456780',
          plan: '3 Months',
          fee: 4000,
          expiryDate: DateTime.now().add(const Duration(days: 45)),
          isPaid: true,
        ),
      ];
      _saveMembers();
    }
  }

  Future<void> _saveMembers() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(members.map((e) => e.toJson()).toList());
    await prefs.setString('gym_members', encoded);
  }

  int get expiringSoonCount {
    final now = DateTime.now();
    return members.where((m) {
      final diff = m.expiryDate.difference(now).inDays;
      return diff <= 7;
    }).length;
  }

  double get totalRevenue {
    return members.fold(0, (sum, m) => sum + m.fee);
  }

  Future<void> _sendWhatsAppReminder(Member m) async {
    final formattedDate = DateFormat('dd MMM yyyy').format(m.expiryDate);
    final upiLink = "upi://pay?pa=$gymUpiId&pn=YOUR%20GYM&am=${m.fee.toInt()}&cu=INR";
    final message =
        "Namaste ${m.name}! 💪\n\nAapki *YOUR GYM* membership (${m.plan}) *$formattedDate* ko expire ho rahi hai.\n\nRenewal Fees: *₹${m.fee.toInt()}*\nDirect UPI se pay karein:\n$upiLink\n\nYa gym reception par renew karwayein. Keep lifting! 🏋️‍♂️";

    final cleanPhone = m.phone.replaceAll(RegExp(r'[^0-9]'), '');
    final phoneWithCode = cleanPhone.length == 10 ? '91$cleanPhone' : cleanPhone;
    final url = Uri.parse(
        "https://wa.me/$phoneWithCode?text=${Uri.encodeComponent(message)}");

    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp open nahi ho paya!')),
        );
      }
    }
  }

  void _renewMember(Member m) {
    setState(() {
      int daysToAdd = m.plan == '3 Months'
          ? 90
          : m.plan == '6 Months'
              ? 180
              : m.plan == '1 Year'
                  ? 365
                  : 30;
      m.expiryDate = DateTime.now().add(Duration(days: daysToAdd));
      m.isPaid = true;
    });
    _saveMembers();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${m.name} ki membership renew ho gayi! ✅')),
    );
  }

  void _showAddMemberSheet() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final feeCtrl = TextEditingController(text: '1500');
    String selectedPlan = '1 Month';
    int days = 30;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: StatefulBuilder(
          builder: (context, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Naya Member Add Karein',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Member Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'WhatsApp Number (10 digits)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedPlan,
                decoration: const InputDecoration(
                  labelText: 'Membership Plan',
                  border: OutlineInputBorder(),
                ),
                items: ['1 Month', '3 Months', '6 Months', '1 Year']
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (val) {
                  setModalState(() {
                    selectedPlan = val!;
                    if (val == '1 Month') {
                      days = 30;
                      feeCtrl.text = '1500';
                    } else if (val == '3 Months') {
                      days = 90;
                      feeCtrl.text = '4000';
                    } else if (val == '6 Months') {
                      days = 180;
                      feeCtrl.text = '7500';
                    } else {
                      days = 365;
                      feeCtrl.text = '14000';
                    }
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: feeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Fees (₹)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF5722),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  if (nameCtrl.text.isEmpty || phoneCtrl.text.isEmpty) return;
                  setState(() {
                    members.insert(
                      0,
                      Member(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        name: nameCtrl.text.trim(),
                        phone: phoneCtrl.text.trim(),
                        plan: selectedPlan,
                        fee: double.tryParse(feeCtrl.text) ?? 1500,
                        expiryDate: DateTime.now().add(Duration(days: days)),
                        isPaid: true,
                      ),
                    );
                  });
                  _saveMembers();
                  Navigator.pop(ctx);
                },
                child: const Text('Save Member', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.fitness_center, color: Color(0xFFFF5722)),
            SizedBox(width: 10),
            Text('YOUR GYM', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      body: Column(
        children: [
          // Top Stats Cards
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                _statCard('Total Members', '${members.length}', Colors.blue),
                const SizedBox(width: 8),
                _statCard('Expiring (7d)', '$expiringSoonCount', Colors.orange),
                const SizedBox(width: 8),
                _statCard('Collection', '₹${totalRevenue.toInt()}', Colors.green),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Members & Renewal Alerts',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: members.length,
              itemBuilder: (context, index) {
                final m = members[index];
                final daysLeft = m.expiryDate.difference(DateTime.now()).inDays;
                final isUrgent = daysLeft <= 7;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    title: Text(
                      m.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${m.plan} • ₹${m.fee.toInt()}\n${daysLeft < 0 ? "Expired (${daysLeft.abs()}d ago)" : "Expires in $daysLeft days"}',
                      style: TextStyle(
                        color: isUrgent ? Colors.orangeAccent : Colors.grey[400],
                      ),
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Send WhatsApp Reminder',
                          icon: const Icon(Icons.send, color: Colors.greenAccent),
                          onPressed: () => _sendWhatsAppReminder(m),
                        ),
                        IconButton(
                          tooltip: 'Mark Renewed',
                          icon: const Icon(Icons.autorenew, color: Colors.cyanAccent),
                          onPressed: () => _renewMember(m),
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
        backgroundColor: const Color(0xFFFF5722),
        foregroundColor: Colors.white,
        onPressed: _showAddMemberSheet,
        icon: const Icon(Icons.person_add),
        label: const Text('Add Member'),
      ),
    );
  }

  Widget _statCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
