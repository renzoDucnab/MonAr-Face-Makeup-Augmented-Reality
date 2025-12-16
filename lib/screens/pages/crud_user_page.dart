import 'package:flutter/material.dart';
import '../../services/user_service.dart';
import 'crud_user_form_page.dart';

class CrudUsersPage extends StatefulWidget {
  final String token;

  const CrudUsersPage({super.key, required this.token});

  @override
  State<CrudUsersPage> createState() => _CrudUsersPageState();
}

class _CrudUsersPageState extends State<CrudUsersPage> {
  late UserService _userService;
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = "";

  int _currentPage = 1;
  int _totalPages = 1;
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _userService = UserService(token: widget.token);
    fetchUsers();
  }

  Future<void> fetchUsers({int page = 1, String search = ""}) async {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = "";
    });

    final result = await _userService.fetchUsers(page: page, search: search);
    if (result["success"]) {
      setState(() {
        _users = List<Map<String, dynamic>>.from(result["data"]);
        _currentPage = result["current_page"] ?? 1;
        _totalPages = result["total_pages"] ?? 1;
      });
    } else {
      setState(() {
        _hasError = true;
        _errorMessage = result["message"] ?? "Failed to fetch users";
      });
    }

    setState(() => _isLoading = false);
  }

  Future<void> _deleteUser(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Are you sure you want to delete this user?"),
        content: const Text("You won't be able to revert this."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final result = await _userService.deleteUser(id);
      if (result["success"]) {
        fetchUsers(page: _currentPage, search: _searchQuery);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("User deleted successfully")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result["message"] ?? "Failed")),
        );
      }
    }
  }

  Future<void> _openForm() async {
    final success = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CrudUserFormPage(token: widget.token),
      ),
    );

    if (success == true) {
      fetchUsers(page: _currentPage, search: _searchQuery);
    }
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: CircleAvatar(
          radius: 24,
          backgroundImage: user["profile"] != null && user["profile"].isNotEmpty
              ? NetworkImage(user["profile"])
              : null,
          child: user["profile"] == null || user["profile"].isEmpty
              ? const Icon(Icons.person, size: 32, color: Colors.grey)
              : null,
          backgroundColor: Colors.grey[200],
        ),
        title: Text(user["name"] ?? "-"),
        subtitle: Text(user["email"] ?? "-"),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              onPressed: _openForm, // opens form for creating new user
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _deleteUser(user["id"]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPagination() {
    if (_totalPages <= 1) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _currentPage > 1
                ? () => fetchUsers(page: _currentPage - 1, search: _searchQuery)
                : null,
          ),
          Text("Page $_currentPage of $_totalPages"),
          IconButton(
            icon: const Icon(Icons.arrow_forward),
            onPressed: _currentPage < _totalPages
                ? () => fetchUsers(page: _currentPage + 1, search: _searchQuery)
                : null,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                _searchQuery = value;
                fetchUsers(page: 1, search: value); // reset to page 1 on search
              },
              decoration: InputDecoration(
                hintText: "Search users...",
                prefixIcon: const Icon(Icons.search),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _hasError
                    ? Center(child: Text(_errorMessage))
                    : _users.isEmpty
                        ? const Center(child: Text("No users found"))
                        : ListView.builder(
                            itemCount: _users.length,
                            itemBuilder: (_, index) =>
                                _buildUserCard(_users[index]),
                          ),
          ),
          _buildPagination(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openForm,
        child: const Icon(Icons.add),
      ),
    );
  }
}
