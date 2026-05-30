import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'bai51.dart';
import 'bai53.dart';
import 'bai6.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const UngDungChuong5());
}

class UngDungChuong5 extends StatelessWidget {
  const UngDungChuong5({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chương 5 - Firebase',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
      ),
      home: const TrangChinh(),
    );
  }
}

class TrangChinh extends StatefulWidget {
  const TrangChinh({super.key});

  @override
  State<TrangChinh> createState() => _TrangChinhState();
}

class _TrangChinhState extends State<TrangChinh> {
  int _tabDangChon = 0;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        final user = snapshot.data;
        final uid = user?.uid ?? 'chua_dang_nhap';

        return Scaffold(
          body: IndexedStack(
            index: _tabDangChon,
            children: [
              const Bai51DangNhapPage(),

              // Có key theo uid để sau khi đăng nhập thì tab Bài 5.3 tự dựng lại
              Bai53SanPhamPage(
                key: ValueKey('bai53_$uid'),
              ),

              // Có key theo uid để sau khi đăng nhập thì tab Bài 6 tự tải lại dữ liệu ví
              Bai6ViDienTuPage(
                key: ValueKey('bai6_$uid'),
              ),
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _tabDangChon,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: Colors.deepPurple,
            onTap: (index) {
              setState(() {
                _tabDangChon = index;
              });
            },
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.login),
                label: 'Bài 5.1',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.shopping_bag),
                label: 'Bài 5.3',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.account_balance_wallet),
                label: 'Bài 6',
              ),
            ],
          ),
        );
      },
    );
  }
}