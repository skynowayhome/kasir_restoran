import 'package:flutter/material.dart';
import '../models/menu.dart';
import '../models/cart_item.dart';
import '../database/db_helper.dart';
import 'manage_menu_screen.dart';
import 'history_screen.dart';
import 'login_screen.dart'; 

class PosHomeScreen extends StatefulWidget {
  const PosHomeScreen({super.key});

  @override
  State<PosHomeScreen> createState() => _PosHomeScreenState();
}

class _PosHomeScreenState extends State<PosHomeScreen> {
  final DbHelper _dbHelper = DbHelper();
  
  // List untuk fitur Search
  List<Menu> _allMenus = []; 
  List<Menu> _availableMenus = []; 
  
  List<CartItem> _cart = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMenusFromDatabase();
  }

  // MENGAMBIL DATA DARI SQLITE
  Future<void> _loadMenusFromDatabase() async {
    final data = await _dbHelper.getMenus();
    
    if (data.isEmpty) {
      await _dbHelper.insertMenu({'nama_menu': 'Caramel Jelly', 'harga': 40000});
      await _dbHelper.insertMenu({'nama_menu': 'Mocha Jelly', 'harga': 35000});
      await _dbHelper.insertMenu({'nama_menu': 'Tuna Panini', 'harga': 70000});
      await _dbHelper.insertMenu({'nama_menu': 'Fried Rice', 'harga': 25000});
      
      final newData = await _dbHelper.getMenus();
      setState(() {
        _allMenus = newData.map((e) => Menu.fromMap(e)).toList();
        _availableMenus = _allMenus; 
        _isLoading = false;
      });
    } else {
      setState(() {
        _allMenus = data.map((e) => Menu.fromMap(e)).toList();
        _availableMenus = _allMenus; 
        _isLoading = false;
      });
    }
  }

  // LOGIKA PENCARIAN (SEARCH)
  void _runFilter(String enteredKeyword) {
    List<Menu> results = [];
    if (enteredKeyword.isEmpty) {
      results = _allMenus;
    } else {
      results = _allMenus
          .where((menu) =>
              menu.namaMenu.toLowerCase().contains(enteredKeyword.toLowerCase()))
          .toList();
    }

    setState(() {
      _availableMenus = results; 
    });
  }

  int get _totalCartPrice => _cart.fold<int>(0, (int sum, CartItem item) => sum + item.subtotal);

  void _addToCart(Menu menu) {
    setState(() {
      final existingItemIndex = _cart.indexWhere((item) => item.menu.id == menu.id);
      if (existingItemIndex != -1) {
        _cart[existingItemIndex].quantity++;
      } else {
        _cart.add(CartItem(menu: menu));
      }
    });
  }

  void _updateQuantity(int index, int newQuantity) {
    setState(() {
      if (newQuantity <= 0) {
        _cart.removeAt(index);
      } else {
        _cart[index].quantity = newQuantity;
      }
    });
  }

  // PAYMENT & CHECKOUT LOGIC
  void _showCheckoutDialog() {
    String selectedMethod = 'Cash'; 
    int cashReceived = 0;
    final TextEditingController customerNameController = TextEditingController(); 

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            int change = cashReceived - _totalCartPrice;
            bool isCashValid = cashReceived >= _totalCartPrice;

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: double.maxFinite, 
                child: SingleChildScrollView( 
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Kotak input nama pelanggan
                      TextField(
                        controller: customerNameController,
                        decoration: const InputDecoration(
                          labelText: 'Customer Name',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person),
                        ),
                      ),
                      const SizedBox(height: 15),

                      SegmentedButton<String>(
                        showSelectedIcon: false, 
                        segments: const [
                          ButtonSegment(value: 'Cash', label: Text('Cash')),
                          ButtonSegment(value: 'QRIS', label: Text('QRIS')),
                          ButtonSegment(value: 'Bank', label: Text('Transfer')),
                        ],
                        selected: {selectedMethod},
                        onSelectionChanged: (Set<String> newSelection) {
                          setStateDialog(() {
                            selectedMethod = newSelection.first;
                          });
                        },
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.resolveWith<Color>(
                            (Set<WidgetState> states) {
                              if (states.contains(WidgetState.selected)) {
                                return Colors.teal.withValues(alpha: 0.2); 
                              }
                              return Colors.transparent;
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      if (selectedMethod == 'Cash') ...[
                        TextField(
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Cash Received (Rp)',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.payments),
                          ),
                          onChanged: (value) {
                            setStateDialog(() {
                              cashReceived = int.tryParse(value) ?? 0;
                            });
                          },
                        ),
                        const SizedBox(height: 15),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total Bill:', style: TextStyle(fontSize: 16)),
                            Text('Rp $_totalCartPrice', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Change:', style: TextStyle(fontSize: 16)),
                            Text(
                              change >= 0 ? 'Rp $change' : 'Insufficient',
                              style: TextStyle(
                                fontSize: 16, 
                                fontWeight: FontWeight.bold, 
                                color: change >= 0 ? Colors.green : Colors.red
                              ),
                            ),
                          ],
                        ),
                      ] else if (selectedMethod == 'QRIS') ...[
                        const Icon(Icons.qr_code_2, size: 120, color: Colors.teal),
                        const SizedBox(height: 10),
                        const Text('Scan this QR code to pay', style: TextStyle(color: Colors.grey)),
                      ] else if (selectedMethod == 'Bank') ...[
                        const Icon(Icons.account_balance, size: 80, color: Colors.teal),
                        const SizedBox(height: 15),
                        const Text('BCA Virtual Account:', style: TextStyle(color: Colors.grey)),
                        const Text('1234-5678-9012', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                  onPressed: () {
                    if (customerNameController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter customer name!'), backgroundColor: Colors.red)
                      );
                      return;
                    }
                    if (selectedMethod == 'Cash' && !isCashValid) {
                       ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Insufficient cash!'), backgroundColor: Colors.red)
                      );
                      return;
                    }

                    Navigator.pop(context); 
                    _processTransaction(customerNameController.text.trim()); 
                  },
                  child: const Text('CONFIRM PAYMENT'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _processTransaction(String customerName) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Colors.teal),
              SizedBox(height: 20),
              Text('Printing Receipt & Saving...', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        );
      },
    );

    try {
      String currentDate = DateTime.now().toString().substring(0, 16);

      // Simpan nama pelanggan ke tabel transaksi
      int idTransaksiBaru = await _dbHelper.insertTransaksi({
        'id_kasir': 1, 
        'nama_customer': customerName, 
        'tanggal': currentDate,
        'total_harga': _totalCartPrice,
      });

      for (var item in _cart) {
        await _dbHelper.insertDetailTransaksi({
          'id_transaksi': idTransaksiBaru,
          'id_menu': item.menu.id,
          'jumlah': item.quantity,
          'subtotal': item.subtotal,
        });
      }

      await Future.delayed(const Duration(seconds: 1));
      if (mounted) Navigator.pop(context);

      setState(() {
        _cart.clear();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Success! Receipt for $customerName printed.'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('POS Restaurant', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: const Icon(Icons.restaurant_menu), 
            tooltip: 'Manage Menu',
            onPressed: () {
              Navigator.push(
                context, 
                MaterialPageRoute(builder: (context) => const ManageMenuScreen())
              ).then((value) {
                _loadMenusFromDatabase();
              });
            }
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Transaction History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HistoryScreen()),
              );
            },
          ),
          // ==========================================================
          // FITUR BARU: Tombol Logout
          // ==========================================================
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            tooltip: 'Logout',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Logout'),
                  content: const Text('Are you sure you want to log out?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context), 
                      child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context); // Tutup dialog
                        // Pindah ke Login dan hancurkan rute sebelumnya
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (context) => const LoginScreen()),
                          (route) => false, 
                        );
                      },
                      child: const Text('LOGOUT', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 10), // Jarak di tepi kanan
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : Column(
            children: [
              // DAFTAR MENU
              Expanded(
                flex: 5,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Menu List', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),

                      // Kotak Pencarian (Search Bar)
                      TextField(
                        onChanged: (value) => _runFilter(value), 
                        decoration: InputDecoration(
                          labelText: 'Search menu...',
                          prefixIcon: const Icon(Icons.search, color: Colors.teal),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(vertical: 0),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide(color: Colors.teal.shade200),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Grid Menu
                      Expanded(
                        child: _availableMenus.isEmpty 
                        ? const Center(child: Text('Menu not found', style: TextStyle(color: Colors.grey))) 
                        : GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 1.1,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: _availableMenus.length,
                          itemBuilder: (context, index) {
                            final menu = _availableMenus[index];
                            return GestureDetector(
                              onTap: () => _addToCart(menu),
                              child: Card(
                                elevation: 2,
                                color: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.fastfood, size: 40, color: Colors.teal),
                                      const SizedBox(height: 10),
                                      Text(
                                        menu.namaMenu,
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text('Rp ${menu.harga}', style: TextStyle(color: Colors.teal[700], fontSize: 13)),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // KERANJANG BELANJA
              Expanded(
                flex: 4,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, -5))],
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Active Order', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const Divider(height: 20),
                      
                      Expanded(
                        child: _cart.isEmpty
                            ? const Center(child: Text('Cart is empty', style: TextStyle(color: Colors.grey)))
                            : ListView.builder(
                                itemCount: _cart.length,
                                itemBuilder: (context, index) {
                                  final item = _cart[index];
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(color: Colors.teal[50], borderRadius: BorderRadius.circular(10)),
                                      child: const Icon(Icons.fastfood, color: Colors.teal),
                                    ),
                                    title: Text(item.menu.namaMenu, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                    subtitle: Text('Rp ${item.subtotal}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent), onPressed: () => _updateQuantity(index, item.quantity - 1)),
                                        Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                        IconButton(icon: const Icon(Icons.add_circle_outline, color: Colors.teal), onPressed: () => _updateQuantity(index, item.quantity + 1)),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                      
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text('Rp $_totalCartPrice', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal[800])),
                        ],
                      ),
                      const SizedBox(height: 15),
                      
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                          onPressed: _cart.isEmpty ? null : _showCheckoutDialog, 
                          child: const Text('CHECKOUT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.2)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
    );
  }
}