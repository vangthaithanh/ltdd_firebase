import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

class Bai51DangNhapPage extends StatelessWidget {
  const Bai51DangNhapPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const _FormDangNhap();
        }

        return _TrangTaiKhoan(user: user);
      },
    );
  }
}

class _FormDangNhap extends StatefulWidget {
  const _FormDangNhap();

  @override
  State<_FormDangNhap> createState() => _FormDangNhapState();
}

class _FormDangNhapState extends State<_FormDangNhap> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _matKhauController = TextEditingController();

  bool _dangXuLy = false;
  bool _anMatKhau = true;

  @override
  void dispose() {
    _emailController.dispose();
    _matKhauController.dispose();
    super.dispose();
  }

  void _hienThongBao(String noiDung) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(noiDung)),
    );
  }

  Future<void> _dongBoHoSoVi(User user) async {
    final email = user.email ?? '';
    final ref = FirebaseFirestore.instance
        .collection('vi_dien_tu_simple')
        .doc(user.uid);

    final doc = await ref.get();

    if (doc.exists) {
      await ref.set({
        'uid': user.uid,
        'email': email,
        'emailTimKiem': email.toLowerCase(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return;
    }

    await ref.set({
      'uid': user.uid,
      'email': email,
      'emailTimKiem': email.toLowerCase(),
      'hoTen': user.displayName ?? '',
      'soDienThoai': '',
      'soDu': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _dangNhapEmailMatKhau() async {
    final email = _emailController.text.trim();
    final matKhau = _matKhauController.text.trim();

    if (email.isEmpty || matKhau.isEmpty) {
      _hienThongBao('Vui lòng nhập email và mật khẩu.');
      return;
    }

    setState(() {
      _dangXuLy = true;
    });

    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: matKhau,
      );

      final user = userCredential.user;
      if (user != null) {
        await _dongBoHoSoVi(user);
      }

      _emailController.clear();
      _matKhauController.clear();
      _hienThongBao('Đăng nhập thành công.');
    } on FirebaseAuthException catch (e) {
      _hienThongBao('Lỗi đăng nhập: ${e.message ?? e.code}');
    } catch (e) {
      _hienThongBao('Lỗi đăng nhập: $e');
    } finally {
      if (mounted) {
        setState(() {
          _dangXuLy = false;
        });
      }
    }
  }

  Future<void> _dangKyEmailMatKhau() async {
    final email = _emailController.text.trim();
    final matKhau = _matKhauController.text.trim();

    if (email.isEmpty || matKhau.isEmpty) {
      _hienThongBao('Vui lòng nhập email và mật khẩu.');
      return;
    }

    if (matKhau.length < 6) {
      _hienThongBao('Mật khẩu phải có ít nhất 6 ký tự.');
      return;
    }

    setState(() {
      _dangXuLy = true;
    });

    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: matKhau,
      );

      final user = userCredential.user;
      if (user != null) {
        await _dongBoHoSoVi(user);
      }

      _emailController.clear();
      _matKhauController.clear();
      _hienThongBao('Đăng ký thành công.');
    } on FirebaseAuthException catch (e) {
      _hienThongBao('Lỗi đăng ký: ${e.message ?? e.code}');
    } catch (e) {
      _hienThongBao('Lỗi đăng ký: $e');
    } finally {
      if (mounted) {
        setState(() {
          _dangXuLy = false;
        });
      }
    }
  }

  Future<void> _quenMatKhau() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      _hienThongBao('Nhập email trước khi bấm quên mật khẩu.');
      return;
    }

    setState(() {
      _dangXuLy = true;
    });

    try {
      await _auth.sendPasswordResetEmail(email: email);
      _hienThongBao('Đã gửi email đặt lại mật khẩu.');
    } on FirebaseAuthException catch (e) {
      _hienThongBao('Lỗi quên mật khẩu: ${e.message ?? e.code}');
    } catch (e) {
      _hienThongBao('Lỗi quên mật khẩu: $e');
    } finally {
      if (mounted) {
        setState(() {
          _dangXuLy = false;
        });
      }
    }
  }

  Future<void> _dangNhapGoogle() async {
    setState(() {
      _dangXuLy = true;
    });

    try {
      final googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        _hienThongBao('Bạn đã hủy đăng nhập Google.');
        return;
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;
      if (user != null) {
        await _dongBoHoSoVi(user);
      }

      _hienThongBao('Đăng nhập Google thành công.');
    } on FirebaseAuthException catch (e) {
      _hienThongBao('Lỗi Google Sign-In: ${e.message ?? e.code}');
    } catch (e) {
      _hienThongBao('Lỗi Google Sign-In: $e');
    } finally {
      if (mounted) {
        setState(() {
          _dangXuLy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8f8f8),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xffffe3ef),
                    ),
                    child: const Icon(
                      Icons.lock_person,
                      size: 42,
                      color: Colors.pink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Appwrite App',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.pink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Bài 5.1 - Firebase Authentication',
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 30),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _matKhauController,
                    obscureText: _anMatKhau,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _anMatKhau = !_anMatKhau;
                          });
                        },
                        icon: Icon(
                          _anMatKhau
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _dangXuLy ? null : _dangNhapEmailMatKhau,
                      icon: const Icon(Icons.login),
                      label: const Text('Sign in'),
                    ),
                  ),
                  TextButton(
                    onPressed: _dangXuLy ? null : _dangKyEmailMatKhau,
                    child: const Text('Create Account'),
                  ),
                  TextButton(
                    onPressed: _dangXuLy ? null : _quenMatKhau,
                    child: const Text('Quên mật khẩu?'),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Hoặc đăng nhập bằng',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _dangXuLy ? null : _dangNhapGoogle,
                      icon: const Icon(Icons.g_mobiledata, size: 32),
                      label: const Text('Google'),
                    ),
                  ),
                  if (_dangXuLy) ...[
                    const SizedBox(height: 20),
                    const CircularProgressIndicator(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TrangTaiKhoan extends StatelessWidget {
  const _TrangTaiKhoan({required this.user});

  final User user;

  Future<void> _dangXuat() async {
    await GoogleSignIn().signOut();
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _dongBoLaiHoSo() async {
    final email = user.email ?? '';
    final ref = FirebaseFirestore.instance
        .collection('vi_dien_tu_simple')
        .doc(user.uid);

    final doc = await ref.get();
    if (doc.exists) {
      await ref.set({
        'uid': user.uid,
        'email': email,
        'emailTimKiem': email.toLowerCase(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return;
    }

    await ref.set({
      'uid': user.uid,
      'email': email,
      'emailTimKiem': email.toLowerCase(),
      'hoTen': user.displayName ?? '',
      'soDienThoai': '',
      'soDu': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text('Bài 5.1 - Tài khoản'),
        actions: [
          IconButton(
            tooltip: 'Đăng xuất',
            onPressed: _dangXuat,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_user,
                    size: 76,
                    color: Colors.green,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Đăng nhập thành công',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Email: ${user.email ?? 'Không có email'}'),
                  const SizedBox(height: 8),
                  SelectableText('UID: ${user.uid}'),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await _dongBoLaiHoSo();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Đã đồng bộ hồ sơ ví điện tử.'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.account_balance_wallet),
                      label: const Text('Đồng bộ hồ sơ ví điện tử'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _dangXuat,
                      icon: const Icon(Icons.logout),
                      label: const Text('Đăng xuất'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
