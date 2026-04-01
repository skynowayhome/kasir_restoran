import 'package:flutter/material.dart';
import '../database/db_helper.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final DbHelper _dbHelper = DbHelper();
  List<Map<String, dynamic>> _transaksiList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  // Mengambil daftar riwayat transaksi utama
  Future<void> _loadHistory() async {
    final data = await _dbHelper.getRiwayatTransaksi(); // Pastikan nama fungsi ini sesuai dengan yang ada di db_helper kamu
    setState(() {
      _transaksiList = data;
      _isLoading = false;
    });
  }

  // Memunculkan Pop-up Detail
  void _showDetailDialog(Map<String, dynamic> transaksi) async {
    // 1. Ambil detail item dari SQLite menggunakan fungsi yang baru kita buat
    final detailData = await _dbHelper.getDetailTransaksi(transaksi['id']);

    if (!mounted) return;

    // 2. Tampilkan Dialog
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Column(
            children: [
              const Icon(Icons.receipt_long, size: 50, color: Colors.teal),
              const SizedBox(height: 10),
              Text('Order #${transaksi['id']} - ${transaksi['nama_customer']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              Text(transaksi['tanggal'], style: const TextStyle(fontSize: 14, color: Colors.grey)),
              const Divider(thickness: 1.5),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true, // Agar tinggi listview menyesuaikan isi
              itemCount: detailData.length,
              itemBuilder: (context, index) {
                final item = detailData[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${item['jumlah']}x ${item['nama_menu']}', 
                          style: const TextStyle(fontSize: 16)
                        ),
                      ),
                      Text('Rp ${item['subtotal']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [
            const Divider(thickness: 1.5),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  Text('Rp ${transaksi['total_harga']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.teal)),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                onPressed: () => Navigator.pop(context),
                child: const Text('CLOSE RECEIPT'),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Transaction History', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _transaksiList.isEmpty
              ? const Center(child: Text('No transactions yet.', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _transaksiList.length,
                  itemBuilder: (context, index) {
                    final trx = _transaksiList[index];
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.receipt, color: Colors.teal),
                        ),
                        title: Text('Order #${trx['id']} - ${trx['nama_customer']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text('Date: ${trx['tanggal']}'),
                        ),
                        trailing: Text('Rp ${trx['total_harga']}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal, fontSize: 16)),  
                        onTap: () => _showDetailDialog(trx), 
                      ),
                    );
                  },
                ),
    );
  }
}