import 'package:flutter/material.dart';
import '../database/db_helper.dart';

class ManageMenuScreen extends StatefulWidget {
  const ManageMenuScreen({super.key});

  @override
  State<ManageMenuScreen> createState() => _ManageMenuScreenState();
}

class _ManageMenuScreenState extends State<ManageMenuScreen> {
  final DbHelper _dbHelper = DbHelper();
  List<Map<String, dynamic>> _menuList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshMenu();
  }

  // Fungsi membaca data dari database SQLite
  Future<void> _refreshMenu() async {
    final data = await _dbHelper.getMenus();
    setState(() {
      _menuList = data;
      _isLoading = false;
    });
  }

  // Dialog Form (Bottom Sheet) untuk Tambah / Edit Menu
  void _showForm(int? id) async {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController priceController = TextEditingController();

    // Jika id tidak null, berarti kita sedang mode EDIT, isi form dengan data lama
    if (id != null) {
      final existingMenu = _menuList.firstWhere((element) => element['id'] == id);
      nameController.text = existingMenu['nama_menu'];
      priceController.text = existingMenu['harga'].toString();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          top: 20, 
          left: 20, 
          right: 20,
          // Tambahan jarak bawah agar tidak tertutup keyboard HP
          bottom: MediaQuery.of(context).viewInsets.bottom + 20, 
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Center(
              child: Text(
                id == null ? 'Add New Menu' : 'Edit Menu',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Menu Name (e.g., Burger)', 
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.fastfood),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Price (e.g., 25000)', 
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.monetization_on),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal, 
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                ),
                onPressed: () async {
                  if (nameController.text.trim().isEmpty || priceController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please fill all fields!'), backgroundColor: Colors.red)
                    );
                    return;
                  }

                  if (id == null) {
                    // Tambah Menu Baru
                    await _dbHelper.insertMenu({
                      'nama_menu': nameController.text.trim(),
                      'harga': int.parse(priceController.text.trim()),
                    });
                  } else {
                    // Edit Menu Lama
                    await _dbHelper.updateMenu({
                      'id': id,
                      'nama_menu': nameController.text.trim(),
                      'harga': int.parse(priceController.text.trim()),
                    });
                  }
                  
                  // Pengecekan keamanan Context sebelum menutup BottomSheet
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  
                  // Segarkan daftar menu
                  _refreshMenu();
                },
                child: Text(id == null ? 'SAVE MENU' : 'UPDATE MENU', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  // Fungsi Hapus Menu
  void _deleteMenu(int id) async {
    // Tampilkan dialog konfirmasi sebelum menghapus
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Menu'),
        content: const Text('Are you sure you want to delete this menu?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _dbHelper.deleteMenu(id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Menu deleted successfully'), backgroundColor: Colors.green)
                );
                _refreshMenu();
              }
            },
            child: const Text('DELETE', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Manage Menu', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _menuList.isEmpty
              ? const Center(child: Text('No menu available. Please add some!', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _menuList.length,
                  itemBuilder: (context, index) {
                    final menu = _menuList[index];
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.fastfood, color: Colors.teal),
                        ),
                        title: Text(menu['nama_menu'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        subtitle: Text(
                          'Rp ${menu['harga']}', 
                          style: TextStyle(color: Colors.teal[700], fontWeight: FontWeight.w600)
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => _showForm(menu['id']), 
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteMenu(menu['id']), 
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        onPressed: () => _showForm(null), // id null = Tambah Baru
        icon: const Icon(Icons.add),
        label: const Text('Add Menu', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}