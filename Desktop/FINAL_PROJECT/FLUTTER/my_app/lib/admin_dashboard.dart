import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
// Imports needed based on your project structure
import '../models/soil_scan.dart';
import '../providers/scan_provider.dart';
import '../screens/scan_form_screen.dart'; // Assuming you have this

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  // ✅ NAVIGATION STATE
  int _selectedIndex = 0;

  // ✅ AGRICULTURE THEME COLORS
  static const Color primaryDark = Color(0xFF14532D); // Deep Green
  static const Color primaryMain = Color(0xFF16A34A); // Leaf Green
  static const Color primaryLight = Color(0xFFDCFCE7); // Light Green
  static const Color accentAmber = Color(0xFFD97706); // Harvest Amber
  static const Color bgBeige = Color(0xFFF7F9F7); // Very light grey/green
  static const Color textDark = Color(0xFF1F2937);
  static const Color cardWhite = Colors.white;

  // ✅ MOCK DATA FOR DEMONSTRATION (Replace with API calls)
  final List<Map<String, dynamic>> _users = [
    {'id': 1, 'name': 'John Doe', 'email': 'john@yucca.com', 'role': 'Farmer'},
    {'id': 2, 'name': 'Jane Smith', 'email': 'jane@yucca.com', 'role': 'Admin'},
    {'id': 3, 'name': 'Mike Ross', 'email': 'mike@yucca.com', 'role': 'Staff'},
  ];

  final List<Map<String, dynamic>> _diseases = [
    {'id': 1, 'name': 'Leaf Rust', 'severity': 'High', 'crops': 'Wheat, Maize'},
    {'id': 2, 'name': 'Root Rot', 'severity': 'Medium', 'crops': 'Beans, Peas'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgBeige,
      body: Row(
        children: [
          // ────────────────────────
          // LEFT SIDEBAR (Based on Image)
          // ────────────────────────
          _buildSidebar(),
          
          // ────────────────────────
          // RIGHT CONTENT AREA
          // ────────────────────────
          Expanded(
            child: _buildContentArea(),
          ),
        ],
      ),
    );
  }

  // ────────────────────────
  // SIDEBAR WIDGET
  // ────────────────────────
  Widget _buildSidebar() {
    return Container(
      width: 280,
      color: primaryDark,
      child: Column(
        children: [
          // 1. USER PROFILE SECTION (Top of Sidebar)
          Container(
            padding: const EdgeInsets.all(24),
            color: const Color(0xFF052E16), // Darker header
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 35,
                  backgroundImage: AssetImage('assets/profile_placeholder.png'), // Add your image
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.person, size: 40, color: Colors.white),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Admin User", // Dynamic Name
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "admin@yucca.com", // Dynamic Email
                  style: TextStyle(
                    color: Colors.green[200],
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white10, height: 1),

          // 2. MENU ITEMS
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 10),
              children: [
                _buildMenuItem(Icons.dashboard, 'Dashboard Overview', 0),
                _buildMenuItem(Icons.group, 'User Management', 1),
                _buildMenuItem(Icons.coronavirus, 'Diseases', 2),
                _buildMenuItem(Icons.lightbulb, 'Farming Tips', 3),
                _buildMenuItem(Icons.science, 'Soil Scans', 4),
                _buildMenuItem(Icons.analytics, 'Analytics', 5),
                _buildMenuItem(Icons.storefront, 'Market', 6),
                _buildMenuItem(Icons.notifications, 'Notifications', 7),
                _buildMenuItem(Icons.settings, 'Settings', 8),
                const Divider(color: Colors.white10, height: 20),
                _buildMenuItem(Icons.logout, 'Logout', 9, isDanger: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title, int index, {bool isDanger = false}) {
    bool isSelected = _selectedIndex == index;
    return ListTile(
      selected: isSelected,
      selectedTileColor: Colors.white.withOpacity(0.1),
      leading: Icon(
        icon,
        color: isSelected ? accentAmber : Colors.white70,
        size: 20,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isSelected ? Colors.white : Colors.white70,
          fontSize: 14,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      onTap: () {
        if (index == 9) {
          _handleLogout();
        } else {
          setState(() => _selectedIndex = index);
        }
      },
    );
  }

  // ────────────────────────
  // CONTENT ROUTER
  // ────────────────────────
  Widget _buildContentArea() {
    // Padding for the main content
    return Padding(
      padding: const EdgeInsets.all(30),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _getView(),
      ),
    );
  }

  Widget _getView() {
    switch (_selectedIndex) {
      case 0: return const DashboardOverviewView();
      case 1: return UserManagementView(users: _users);
      case 2: return DiseasesView(diseases: _diseases);
      case 3: return const GenericCRUDView(title: "Farming Tips");
      case 4: return const SoilScansView();
      case 5: return const GenericCRUDView(title: "Analytics");
      case 6: return const GenericCRUDView(title: "Marketplace");
      case 7: return const GenericCRUDView(title: "Notifications");
      case 8: return const GenericCRUDView(title: "Settings");
      default: return const DashboardOverviewView();
    }
  }

  void _handleLogout() {
    Navigator.of(context).pushNamedAndRemoveUntil('/auth', (route) => false);
  }
}

// ────────────────────────
// SUB-VIEWS (Implementing Logic)
// ────────────────────────

// 1. DASHBOARD OVERVIEW (Charts & Stats)
class DashboardOverviewView extends StatelessWidget {
  const DashboardOverviewView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ScanProvider>(
      builder: (context, provider, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Dashboard Overview",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: _AdminDashboardState.textDark,
              ),
            ),
            const SizedBox(height: 20),
            
            // STATS ROW (Matching the Image's "Earning", "Share" etc)
            Row(
              children: [
                _buildStatCard("Total Scans", "${provider.scans.length}", Icons.scanner, _AdminDashboardState.primaryMain),
                const SizedBox(width: 20),
                _buildStatCard("Active Farmers", "1,240", Icons.people, _AdminDashboardState.accentAmber),
                const SizedBox(width: 20),
                _buildStatCard("Alerts", "12", Icons.warning, Colors.red),
                const SizedBox(width: 20),
                _buildStatCard("Revenue", "\$12,450", Icons.attach_money, Colors.green),
              ],
            ),
            const SizedBox(height: 30),

            // CHARTS SECTION (Bar & Line)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 2, child: _buildBarChart()),
                const SizedBox(width: 20),
                Expanded(child: _buildPieChart()),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _AdminDashboardState.cardWhite,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 24),
                const Icon(Icons.more_vert, color: Colors.grey),
              ],
            ),
            const SizedBox(height: 15),
            Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _AdminDashboardState.textDark)),
            const SizedBox(height: 5),
            Text(title, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart() {
    return Container(
      padding: const EdgeInsets.all(20),
      height: 300,
      decoration: BoxDecoration(color: _AdminDashboardState.cardWhite, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Monthly Yield", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                titlesData: FlTitlesData(show: true, bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (val, meta) => Text('M${val.toInt()+1}')))),
                borderData: FlBorderData(show: false),
                barGroups: [
                  BarChartGroupData(x: 0, barRods: [BarChartRodData(toY: 8, color: _AdminDashboardState.primaryMain)]),
                  BarChartGroupData(x: 1, barRods: [BarChartRodData(toY: 10, color: _AdminDashboardState.primaryMain)]),
                  BarChartGroupData(x: 2, barRods: [BarChartRodData(toY: 14, color: _AdminDashboardState.primaryMain)]),
                  BarChartGroupData(x: 3, barRods: [BarChartRodData(toY: 7, color: _AdminDashboardState.primaryMain)]),
                  BarChartGroupData(x: 4, barRods: [BarChartRodData(toY: 12, color: _AdminDashboardState.primaryMain)]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPieChart() {
    return Container(
      padding: const EdgeInsets.all(20),
      height: 300,
      decoration: BoxDecoration(color: _AdminDashboardState.cardWhite, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Crop Health", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Expanded(
            child: PieChart(
              PieChartData(
                sections: [
                  PieChartSectionData(value: 40, color: _AdminDashboardState.primaryMain, title: 'Good'),
                  PieChartSectionData(value: 30, color: _AdminDashboardState.accentAmber, title: 'Avg'),
                  PieChartSectionData(value: 30, color: Colors.red, title: 'Poor'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 2. USER MANAGEMENT VIEW (Table with CRUD)
class UserManagementView extends StatefulWidget {
  final List<Map<String, dynamic>> users;
  const UserManagementView({super.key, required this.users});

  @override
  State<UserManagementView> createState() => _UserManagementViewState();
}

class _UserManagementViewState extends State<UserManagementView> {
  late List<Map<String, dynamic>> localUsers;

  @override
  void initState() {
    super.initState();
    localUsers = List.from(widget.users);
  }

  void _deleteUser(int id) {
    setState(() => localUsers.removeWhere((u) => u['id'] == id));
  }

  void _addUser() {
    setState(() {
      localUsers.add({'id': localUsers.length + 1, 'name': 'New User', 'email': 'new@yucca.com', 'role': 'Staff'});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("User Management", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: _AdminDashboardState.textDark)),
            ElevatedButton.icon(
              onPressed: _addUser,
              icon: const Icon(Icons.add),
              label: const Text("Add User"),
              style: ElevatedButton.styleFrom(backgroundColor: _AdminDashboardState.primaryMain),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          decoration: BoxDecoration(color: _AdminDashboardState.cardWhite, borderRadius: BorderRadius.circular(12)),
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Name')),
              DataColumn(label: Text('Role')),
              DataColumn(label: Text('Email')),
              DataColumn(label: Text('Actions')),
            ],
            rows: localUsers.map((user) {
              return DataRow(cells: [
                DataCell(Text(user['name'])),
                DataCell(_buildRoleChip(user['role'])),
                DataCell(Text(user['email'])),
                DataCell(Row(
                  children: [
                    IconButton(icon: const Icon(Icons.edit, size: 18, color: Colors.blue), onPressed: () {}),
                    IconButton(icon: const Icon(Icons.delete, size: 18, color: Colors.red), onPressed: () => _deleteUser(user['id'])),
                  ],
                )),
              ]);
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildRoleChip(String role) {
    Color color = role == 'Admin' ? Colors.purple : role == 'Farmer' ? _AdminDashboardState.primaryMain : Colors.grey;
    return Chip(label: Text(role), backgroundColor: color.withOpacity(0.1), labelStyle: TextStyle(color: color));
  }
}

// 3. SOIL SCANS VIEW (List + Recommendations)
class SoilScansView extends StatelessWidget {
  const SoilScansView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ScanProvider>(
      builder: (context, provider, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Soil Scans & Crop Recommendations", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            if (provider.scans.isEmpty)
              const Center(child: Text("No scans found. Add one using the button below."))
            else
              Expanded(
                child: ListView.builder(
                  itemCount: provider.scans.length,
                  itemBuilder: (context, index) {
                    final scan = provider.scans[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 15),
                      child: ListTile(
                        leading: const Icon(Icons.grass, color: _AdminDashboardState.primaryMain),
                        title: Text(scan.location),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: _AdminDashboardState.primaryLight, borderRadius: BorderRadius.circular(8)),
                          child: const Text("Rec: Maize", style: TextStyle(color: _AdminDashboardState.primaryMain, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

// 4. GENERIC VIEW FOR OTHER TABS (Diseases, Tips, Market, etc.)
class GenericCRUDView extends StatelessWidget {
  final String title;
  const GenericCRUDView({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.construction, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 20),
          Text(
            "$title Module",
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const Text("CRUD implementation pending API integration."),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(backgroundColor: _AdminDashboardState.primaryMain),
            child: const Text("Add New Item"),
          )
        ],
      ),
    );
  }
}

// 5. DISEASES VIEW SPECIFIC
class DiseasesView extends StatefulWidget {
  final List<Map<String, dynamic>> diseases;
  const DiseasesView({super.key, required this.diseases});

  @override
  State<DiseasesView> createState() => _DiseasesViewState();
}

class _DiseasesViewState extends State<DiseasesView> {
  late List<Map<String, dynamic>> localDiseases;

  @override
  void initState() {
    super.initState();
    localDiseases = List.from(widget.diseases);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Disease Database", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        GridView.builder(
          shrinkWrap: true,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 1.5),
          itemCount: localDiseases.length,
          itemBuilder: (context, index) {
            final disease = localDiseases[index];
            Color severityColor = disease['severity'] == 'High' ? Colors.red : Colors.orange;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(Icons.bug_report, color: severityColor),
                        Chip(label: Text(disease['severity']), backgroundColor: severityColor.withOpacity(0.1)),
                      ],
                    ),
                    const Spacer(),
                    Text(disease['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(disease['crops'], style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ),
            );
          },
        )
      ],
    );
  }
}