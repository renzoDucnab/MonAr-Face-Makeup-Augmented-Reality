import 'package:flutter/material.dart';
import 'crud_bank_form_page.dart';
import '../../services/bank_service.dart';

class CrudBankPage extends StatefulWidget {
  final String token;
  const CrudBankPage({super.key, required this.token});

  @override
  State<CrudBankPage> createState() => _CrudBankPageState();
}

class _CrudBankPageState extends State<CrudBankPage> {
  late BankService _bankService;
  List<Map<String, dynamic>> _banks = [];
  List<Map<String, dynamic>> _filteredBanks = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _bankService = BankService(token: widget.token);
    fetchBanks();
  }

  Future<void> fetchBanks() async {
    setState(() => _isLoading = true);
    final banks = await _bankService.fetchBanks();
    setState(() {
      _banks = banks;
      _filteredBanks = banks;
      _isLoading = false;
    });
  }

  void _searchBanks(String query) {
    setState(() {
      _filteredBanks = _banks
          .where((b) =>
              (b['bank_name'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(query.toLowerCase()) ||
              (b['account_name'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(query.toLowerCase()) ||
              (b['account_number'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(query.toLowerCase()))
          .toList();
    });
  }

  Future<void> _deleteBank(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Bank?"),
        content: const Text("This action cannot be undone."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel")),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text("Delete")),
        ],
      ),
    );

    if (confirm == true) {
      final result = await _bankService.deleteBank(id);
      if (result['success']) {
        fetchBanks();
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Bank deleted successfully")));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result['message'] ?? "Failed")));
      }
    }
  }

  Future<void> _openBankForm({Map<String, dynamic>? bank}) async {
    final success = await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => BankFormPage(token: widget.token, bank: bank)),
    );
    if (success == true) fetchBanks();
  }

  Widget _buildBankCard(Map<String, dynamic> bank) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        leading: Image.network(bank['qr_code'] ?? '',
            width: 50, height: 50, fit: BoxFit.cover),
        title: Text(bank['bank_name'] ?? '-'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Account: ${bank['account_name'] ?? '-'}"),
            Text("Number: ${bank['account_number'] ?? '-'}"),
            Text("Status: ${bank['status'] ?? '-'}"),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: () => _openBankForm(bank: bank),
              icon: const Icon(Icons.edit, color: Colors.blue),
            ),
            IconButton(
              onPressed: () => _deleteBank(bank['id']),
              icon: const Icon(Icons.delete, color: Colors.red),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Banks")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: _searchBanks,
              decoration: InputDecoration(
                  hintText: "Search banks...",
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  filled: true,
                  fillColor: Colors.white),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredBanks.isEmpty
                    ? const Center(child: Text("No banks found"))
                    : ListView.builder(
                        itemCount: _filteredBanks.length,
                        itemBuilder: (_, i) =>
                            _buildBankCard(_filteredBanks[i]),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openBankForm(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
