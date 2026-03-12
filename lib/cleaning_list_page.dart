import 'package:flutter/material.dart';
import 'database_helper.dart';

class CleaningTreePage extends StatefulWidget {
  const CleaningTreePage({super.key});

  @override
  State<CleaningTreePage> createState() => _CleaningTreePageState();
}

class _CleaningTreePageState extends State<CleaningTreePage> {
  // We use a key to force the FutureBuilder to refresh when we update the DB
  Key _refreshKey = UniqueKey();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('House Cleaning Hierarchy'),
        backgroundColor: Colors.blueGrey,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _refreshKey = UniqueKey()),
          )
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        key: _refreshKey,
        future: DatabaseHelper.instance.getHierarchy(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No cleaning items found. Run the seed script!'));
          }

          final items = snapshot.data!;

          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              
              // Calculate Indentation based on level
              double indent = 0;
              if (item['level'] == 'Object') indent = 32.0;
              if (item['level'] == 'Task') indent = 64.0;

              // Format the date for the subtitle
              String lastCleaned = item['last_cleaned'] != null 
                  ? "Last: ${item['last_cleaned'].toString().split('T')[0]}" 
                  : "Status: Overdue / Never";

              return Padding(
                padding: EdgeInsets.only(left: indent),
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: ListTile(
                    leading: Icon(_getIcon(item['level']), color: Colors.blueGrey),
                    title: Text(
                      item['name'],
                      style: TextStyle(
                        fontWeight: item['level'] == 'Room' ? FontWeight.bold : FontWeight.normal,
                        fontSize: item['level'] == 'Room' ? 18 : 16,
                      ),
                    ),
                    subtitle: Text(lastCleaned),
                    trailing: IconButton(
                      icon: const Icon(Icons.cleaning_services, color: Colors.green),
                      tooltip: 'Mark as Cleaned',
                      onPressed: () async {
                        await DatabaseHelper.instance.markAsCleaned(item['id']);
                        // Refresh the UI
                        setState(() {
                          _refreshKey = UniqueKey();
                        });
                      },
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  IconData _getIcon(String? level) {
    switch (level) {
      case 'Room':
        return Icons.door_front_door;
      case 'Object':
        return Icons.chair;
      case 'Task':
        return Icons.task_alt;
      default:
        return Icons.cleaning_services;
    }
  }
}