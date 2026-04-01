// lib/models/menu.dart

class Menu {
  int? id;
  int? idKategori;
  String namaMenu; 
  int harga;      

  Menu({this.id, this.idKategori, required this.namaMenu, required this.harga});

  // Mengubah Map (dari SQLite) menjadi Objek Dart
  factory Menu.fromMap(Map<String, dynamic> map) {
    return Menu(
      id: map['id'],
      idKategori: map['id_kategori'],
      namaMenu: map['nama_menu'],
      harga: map['harga'],
    );
  }

  // Mengubah Objek Dart menjadi Map (untuk disimpan ke SQLite)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'id_kategori': idKategori,
      'nama_menu': namaMenu,
      'harga': harga,
    };
  }
}