import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Bai6ViDienTuPage extends StatefulWidget {
  const Bai6ViDienTuPage({super.key});

  @override
  State<Bai6ViDienTuPage> createState() => _Bai6ViDienTuPageState();
}

class _Bai6ViDienTuPageState extends State<Bai6ViDienTuPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController _hoTenController = TextEditingController();
  final TextEditingController _sdtController = TextEditingController();
  final TextEditingController _soTienController = TextEditingController();
  final TextEditingController _emailNhanController = TextEditingController();
  final TextEditingController _soTienChuyenController = TextEditingController();

  bool _dangTai = true;
  bool _dangXuLy = false;

  int _cheDo = 0;
  int _khoangThongKe = 30;

  String _email = '';
  String _hoTen = '';
  String _sdt = '';
  double _soDu = 0;

  String? _thongBao;
  bool _laLoi = false;

  List<Map<String, dynamic>> _dsGiaoDich = [];

  CollectionReference<Map<String, dynamic>> get _usersRef {
    return _firestore.collection('vi_dien_tu_simple');
  }

  DocumentReference<Map<String, dynamic>> _userRef(String uid) {
    return _usersRef.doc(uid);
  }

  CollectionReference<Map<String, dynamic>> _giaoDichRef(String uid) {
    return _userRef(uid).collection('giao_dich');
  }

  @override
  void initState() {
    super.initState();
    _taiDuLieu(hienLoading: true);
  }

  @override
  void dispose() {
    _hoTenController.dispose();
    _sdtController.dispose();
    _soTienController.dispose();
    _emailNhanController.dispose();
    _soTienChuyenController.dispose();
    super.dispose();
  }

  Future<void> _taoHoSoNeuChuaCo(User user) async {
    final ref = _userRef(user.uid);
    final doc = await ref.get();
    final email = user.email ?? '';

    if (!doc.exists) {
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
      return;
    }

    await ref.set({
      'uid': user.uid,
      'email': email,
      'emailTimKiem': email.toLowerCase(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _taiDuLieu({bool hienLoading = false}) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;
      setState(() {
        _dangTai = false;
        _thongBao = 'Bạn cần đăng nhập ở tab Bài 5.1 trước khi dùng Bài 6.';
        _laLoi = true;
      });
      return;
    }

    if (hienLoading && mounted) {
      setState(() {
        _dangTai = true;
      });
    }

    try {
      await _taoHoSoNeuChuaCo(user);

      final userDoc = await _userRef(user.uid).get();
      final userData = userDoc.data() ?? {};

      final giaoDichSnapshot = await _giaoDichRef(user.uid)
          .orderBy('createdAt', descending: true)
          .get();

      final ds = giaoDichSnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      if (!mounted) return;

      setState(() {
        _email = userData['email']?.toString() ?? user.email ?? '';
        _hoTen = userData['hoTen']?.toString() ?? '';
        _sdt = userData['soDienThoai']?.toString() ?? '';
        _soDu = userData['soDu'] is num
            ? (userData['soDu'] as num).toDouble()
            : 0;

        _hoTenController.text = _hoTen;
        _sdtController.text = _sdt;
        _dsGiaoDich = ds;
        _dangTai = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _dangTai = false;
      });
      _datThongBao('Lỗi tải dữ liệu ví: $e', true);
    }
  }

  Future<void> _lamMoiSauThaoTac() async {
    try {
      await _taiDuLieu();
    } catch (_) {}
  }

  void _datThongBao(String noiDung, bool laLoi) {
    if (!mounted) return;
    setState(() {
      _thongBao = noiDung;
      _laLoi = laLoi;
    });
  }

  String _dinhDangTien(num soTien) {
    final text = soTien.toStringAsFixed(0);
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return '${text.replaceAllMapped(reg, (match) => '${match[1]}.')} VNĐ';
  }

  double? _docSoTien(String text) {
    final cleaned = text.trim().replaceAll('.', '').replaceAll(',', '');
    return double.tryParse(cleaned);
  }

  Future<void> _luuHoSo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _dangXuLy) return;

    setState(() {
      _dangXuLy = true;
    });

    try {
      await _userRef(user.uid).set({
        'uid': user.uid,
        'email': user.email ?? '',
        'emailTimKiem': (user.email ?? '').toLowerCase(),
        'hoTen': _hoTenController.text.trim(),
        'soDienThoai': _sdtController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _taiDuLieu();
      _datThongBao('Đã lưu profile.', false);
    } catch (e) {
      _datThongBao('Lỗi lưu profile: $e', true);
    } finally {
      if (mounted) {
        setState(() {
          _dangXuLy = false;
        });
      }
    }
  }

  Future<void> _napTien() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _dangXuLy) return;

    final soTien = _docSoTien(_soTienController.text);
    if (soTien == null || soTien <= 0) {
      _datThongBao('Vui lòng nhập số tiền nạp hợp lệ.', true);
      return;
    }

    setState(() {
      _dangXuLy = true;
    });

    try {
      await _taoHoSoNeuChuaCo(user);
      final userRef = _userRef(user.uid);
      final giaoDichRef = _giaoDichRef(user.uid).doc();

      await _firestore.runTransaction((transaction) async {
        transaction.update(userRef, {
          'soDu': FieldValue.increment(soTien),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.set(giaoDichRef, {
          'loai': 'nap_tien',
          'soTien': soTien,
          'moTa': 'Nạp tiền vào ví',
          'doiTacEmail': '',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      _soTienController.clear();
      await _lamMoiSauThaoTac();
      _datThongBao('Nạp tiền thành công.', false);
    } catch (e) {
      _datThongBao('Lỗi nạp tiền: $e', true);
    } finally {
      if (mounted) {
        setState(() {
          _dangXuLy = false;
        });
      }
    }
  }

  Future<void> _rutTien() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _dangXuLy) return;

    final soTien = _docSoTien(_soTienController.text);
    if (soTien == null || soTien <= 0) {
      _datThongBao('Vui lòng nhập số tiền rút hợp lệ.', true);
      return;
    }

    setState(() {
      _dangXuLy = true;
    });

    try {
      await _taoHoSoNeuChuaCo(user);
      final userRef = _userRef(user.uid);
      final giaoDichRef = _giaoDichRef(user.uid).doc();

      await _firestore.runTransaction((transaction) async {
        final userDoc = await transaction.get(userRef);
        final data = userDoc.data() ?? {};
        final soDuHienTai =
        data['soDu'] is num ? (data['soDu'] as num).toDouble() : 0;

        if (soDuHienTai < soTien) {
          throw 'Số dư không đủ. Hiện có ${_dinhDangTien(soDuHienTai)}.';
        }

        transaction.update(userRef, {
          'soDu': FieldValue.increment(-soTien),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.set(giaoDichRef, {
          'loai': 'rut_tien',
          'soTien': soTien,
          'moTa': 'Rút tiền khỏi ví',
          'doiTacEmail': '',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      _soTienController.clear();
      await _lamMoiSauThaoTac();
      _datThongBao('Rút tiền thành công.', false);
    } catch (e) {
      _datThongBao('Lỗi rút tiền: $e', true);
    } finally {
      if (mounted) {
        setState(() {
          _dangXuLy = false;
        });
      }
    }
  }

  Future<DocumentReference<Map<String, dynamic>>?> _timNguoiNhan(
      String email,
      ) async {
    final query = await _usersRef
        .where('emailTimKiem', isEqualTo: email.trim().toLowerCase())
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;
    return query.docs.first.reference;
  }

  Future<void> _chuyenTien() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _dangXuLy) return;

    final emailNhan = _emailNhanController.text.trim().toLowerCase();
    final soTien = _docSoTien(_soTienChuyenController.text);

    if (emailNhan.isEmpty || !emailNhan.contains('@')) {
      _datThongBao('Email người nhận không hợp lệ.', true);
      return;
    }

    if (emailNhan == (user.email ?? '').toLowerCase()) {
      _datThongBao('Không thể chuyển tiền cho chính tài khoản của mình.', true);
      return;
    }

    if (soTien == null || soTien <= 0) {
      _datThongBao('Số tiền chuyển không hợp lệ.', true);
      return;
    }

    setState(() {
      _dangXuLy = true;
    });

    try {
      await _taoHoSoNeuChuaCo(user);

      final receiverRef = await _timNguoiNhan(emailNhan);
      if (receiverRef == null) {
        _datThongBao(
          'Không tìm thấy người nhận. Hãy chuyển cho email tài khoản đã đăng ký/đăng nhập trong app.',
          true,
        );
        return;
      }

      final senderRef = _userRef(user.uid);
      final senderGiaoDichRef = senderRef.collection('giao_dich').doc();
      final receiverGiaoDichRef = receiverRef.collection('giao_dich').doc();

      await _firestore.runTransaction((transaction) async {
        final senderDoc = await transaction.get(senderRef);
        final receiverDoc = await transaction.get(receiverRef);

        if (!receiverDoc.exists) {
          throw 'Người nhận chưa có hồ sơ ví điện tử.';
        }

        final senderData = senderDoc.data() ?? {};
        final receiverData = receiverDoc.data() ?? {};
        final receiverUid = receiverData['uid']?.toString() ?? receiverRef.id;

        if (receiverUid == user.uid) {
          throw 'Không thể chuyển tiền cho chính tài khoản của mình.';
        }

        final senderBalance = senderData['soDu'] is num
            ? (senderData['soDu'] as num).toDouble()
            : 0;

        if (senderBalance < soTien) {
          throw 'Số dư không đủ. Hiện có ${_dinhDangTien(senderBalance)}.';
        }

        transaction.update(senderRef, {
          'soDu': FieldValue.increment(-soTien),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.update(receiverRef, {
          'soDu': FieldValue.increment(soTien),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.set(senderGiaoDichRef, {
          'loai': 'chuyen_di',
          'soTien': soTien,
          'moTa': 'Chuyển tiền cho $emailNhan',
          'doiTacEmail': emailNhan,
          'createdAt': FieldValue.serverTimestamp(),
        });

        transaction.set(receiverGiaoDichRef, {
          'loai': 'chuyen_den',
          'soTien': soTien,
          'moTa': 'Nhận tiền từ ${user.email ?? ''}',
          'doiTacEmail': user.email ?? '',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      _emailNhanController.clear();
      _soTienChuyenController.clear();
      await _lamMoiSauThaoTac();
      _datThongBao('Chuyển khoản thành công.', false);
    } catch (e) {
      _datThongBao('Lỗi chuyển khoản: $e', true);
    } finally {
      if (mounted) {
        setState(() {
          _dangXuLy = false;
        });
      }
    }
  }

  String _tenLoai(String loai) {
    switch (loai) {
      case 'nap_tien':
        return 'Nạp tiền';
      case 'rut_tien':
        return 'Rút tiền';
      case 'chuyen_di':
        return 'Chuyển đi';
      case 'chuyen_den':
        return 'Chuyển đến';
      default:
        return loai;
    }
  }

  Color _mauLoai(String loai) {
    if (loai == 'nap_tien' || loai == 'chuyen_den') {
      return const Color(0xff10b981);
    }
    return const Color(0xffef4444);
  }

  IconData _iconLoai(String loai) {
    if (loai == 'nap_tien') return Icons.south_west_rounded;
    if (loai == 'rut_tien') return Icons.north_east_rounded;
    if (loai == 'chuyen_di') return Icons.arrow_upward_rounded;
    if (loai == 'chuyen_den') return Icons.arrow_downward_rounded;
    return Icons.receipt_long_rounded;
  }

  Future<void> _lamMoi() async {
    await _taiDuLieu();
    _datThongBao('Đã làm mới dữ liệu.', false);
  }

  InputDecoration _inputStyle({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: const Color(0xfff8fafc),
      prefixIcon: Icon(icon, color: const Color(0xff2563eb)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xffe2e8f0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xff2563eb), width: 1.5),
      ),
    );
  }

  Widget _sectionCard({
    required Widget child,
    EdgeInsetsGeometry? margin,
  }) {
    return Container(
      margin: margin ?? const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionTitle({
    required String title,
    required IconData icon,
    String? subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xffeff6ff),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(icon, color: const Color(0xff2563eb)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Color(0xff0f172a),
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xff64748b),
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildThongBao() {
    if (_thongBao == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _laLoi ? const Color(0xfffff1f2) : const Color(0xffecfdf5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _laLoi ? const Color(0xfffb7185) : const Color(0xff34d399),
        ),
      ),
      child: Row(
        children: [
          Icon(
            _laLoi ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            color: _laLoi ? const Color(0xffe11d48) : const Color(0xff059669),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _thongBao!,
              style: TextStyle(
                color:
                _laLoi ? const Color(0xffbe123c) : const Color(0xff047857),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xff1e293b),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Smart Wallet',
                  style: TextStyle(
                    color: Color(0xff0f172a),
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Bài 6 - Ví điện tử',
                  style: TextStyle(
                    color: Color(0xff64748b),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Làm mới',
            onPressed: _dangXuLy ? null : _lamMoi,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xff2563eb),
              fixedSize: const Size(46, 46),
            ),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xff0f172a),
            Color(0xff1d4ed8),
            Color(0xff06b6d4),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff1d4ed8).withOpacity(0.28),
            blurRadius: 28,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white.withOpacity(0.18),
                child: Text(
                  (_hoTen.isNotEmpty ? _hoTen[0] : 'W').toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _hoTen.isEmpty ? 'Người dùng ví' : _hoTen,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xffbfdbfe)),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: _dangXuLy
                    ? null
                    : () {
                  setState(() {
                    _cheDo = _cheDo == 4 ? 0 : 4;
                    _thongBao = null;
                  });
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const Text(
            'Số dư hiện tại',
            style: TextStyle(
              color: Color(0xffbfdbfe),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _dinhDangTien(_soDu),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _miniInfo(Icons.phone_rounded, _sdt.isEmpty ? 'Chưa có SĐT' : _sdt),
              const SizedBox(width: 10),
              _miniInfo(Icons.verified_user_rounded, 'Firebase Auth'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniInfo(IconData icon, String text) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.14),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 17),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutChucNang() {
    return SizedBox(
      height: 104,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _nutChucNang(Icons.add_card_rounded, 'Nạp tiền', 1),
          _nutChucNang(Icons.payments_rounded, 'Rút tiền', 2),
          _nutChucNang(Icons.send_rounded, 'Chuyển', 3),
          _nutChucNang(Icons.manage_accounts_rounded, 'Profile', 4),
        ],
      ),
    );
  }

  Widget _nutChucNang(IconData icon, String label, int value) {
    final dangChon = _cheDo == value;

    return GestureDetector(
      onTap: _dangXuLy
          ? null
          : () {
        setState(() {
          _cheDo = dangChon ? 0 : value;
          _thongBao = null;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 96,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: dangChon ? const Color(0xff2563eb) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: dangChon
                  ? const Color(0xff2563eb).withOpacity(0.28)
                  : Colors.black.withOpacity(0.05),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: dangChon ? Colors.white : const Color(0xff2563eb),
              size: 28,
            ),
            const SizedBox(height: 9),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: dangChon ? Colors.white : const Color(0xff0f172a),
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormDangChon() {
    if (_cheDo == 0) return const SizedBox.shrink();
    if (_cheDo == 4) return _buildProfile();
    if (_cheDo == 3) return _buildChuyenTien();
    return _buildNapRut();
  }

  Widget _buildProfile() {
    return _sectionCard(
      child: Column(
        children: [
          _sectionTitle(
            title: 'Quản lý profile',
            subtitle: 'Cập nhật thông tin cá nhân của ví',
            icon: Icons.badge_rounded,
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _hoTenController,
            decoration: _inputStyle(
              label: 'Họ tên',
              icon: Icons.person_rounded,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _sdtController,
            keyboardType: TextInputType.phone,
            decoration: _inputStyle(
              label: 'Số điện thoại',
              icon: Icons.phone_rounded,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _dangXuLy ? null : _luuHoSo,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff2563eb),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.save_rounded),
              label: const Text(
                'Lưu profile',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNapRut() {
    final laNap = _cheDo == 1;
    final color = laNap ? const Color(0xff10b981) : const Color(0xfff97316);

    return _sectionCard(
      child: Column(
        children: [
          _sectionTitle(
            title: laNap ? 'Nạp tiền vào ví' : 'Rút tiền khỏi ví',
            subtitle: laNap
                ? 'Số tiền sẽ được cộng vào số dư'
                : 'Số tiền sẽ được trừ khỏi số dư',
            icon: laNap ? Icons.add_card_rounded : Icons.payments_rounded,
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _soTienController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: _inputStyle(
              label: 'Số tiền',
              hint: 'Ví dụ: 50000',
              icon: Icons.attach_money_rounded,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _dangXuLy ? null : (laNap ? _napTien : _rutTien),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                elevation: 0,
              ),
              icon: Icon(laNap ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded),
              label: Text(
                laNap ? 'Xác nhận nạp tiền' : 'Xác nhận rút tiền',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChuyenTien() {
    return _sectionCard(
      child: Column(
        children: [
          _sectionTitle(
            title: 'Chuyển khoản',
            subtitle: 'Gửi tiền tới email đã có ví trong app',
            icon: Icons.send_rounded,
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xfffffbeb),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xfffacc15)),
            ),
            child: const Text(
              'Người nhận phải là email Firebase đã đăng ký/đăng nhập trong app. Không chuyển cho chính email của mình.',
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: Color(0xff92400e),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _emailNhanController,
            keyboardType: TextInputType.emailAddress,
            decoration: _inputStyle(
              label: 'Email người nhận',
              icon: Icons.alternate_email_rounded,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _soTienChuyenController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: _inputStyle(
              label: 'Số tiền chuyển',
              icon: Icons.attach_money_rounded,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _dangXuLy ? null : _chuyenTien,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff7c3aed),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.send_rounded),
              label: const Text(
                'Gửi tiền',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThongKe() {
    final moc = DateTime.now().subtract(Duration(days: _khoangThongKe));

    double tienVao = 0;
    double tienRa = 0;

    for (final gd in _dsGiaoDich) {
      final createdAt = gd['createdAt'];
      if (createdAt is! Timestamp) continue;
      if (!createdAt.toDate().isAfter(moc)) continue;

      final loai = gd['loai']?.toString() ?? '';
      final soTien = gd['soTien'] is num ? gd['soTien'] as num : 0;

      if (loai == 'nap_tien' || loai == 'chuyen_den') {
        tienVao += soTien.toDouble();
      } else {
        tienRa += soTien.toDouble();
      }
    }

    return _sectionCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _sectionTitle(
                  title: 'Thống kê dòng tiền',
                  subtitle: 'Theo khoảng thời gian',
                  icon: Icons.analytics_rounded,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: const Color(0xfff1f5f9),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _khoangThongKe,
                    borderRadius: BorderRadius.circular(18),
                    items: const [
                      DropdownMenuItem(value: 30, child: Text('1 tháng')),
                      DropdownMenuItem(value: 90, child: Text('1 quý')),
                      DropdownMenuItem(value: 365, child: Text('1 năm')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _khoangThongKe = value;
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _boxThongKe(
                  title: 'Tiền vào',
                  value: _dinhDangTien(tienVao),
                  color: const Color(0xff10b981),
                  icon: Icons.trending_up_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _boxThongKe(
                  title: 'Tiền ra',
                  value: _dinhDangTien(tienRa),
                  color: const Color(0xffef4444),
                  icon: Icons.trending_down_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _boxThongKe({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLichSu() {
    return _sectionCard(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            title: 'Lịch sử giao dịch',
            subtitle: 'Các giao dịch gần đây',
            icon: Icons.history_rounded,
          ),
          const SizedBox(height: 16),
          if (_dsGiaoDich.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xfff8fafc),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 48,
                    color: Color(0xff94a3b8),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Chưa có giao dịch nào',
                    style: TextStyle(
                      color: Color(0xff64748b),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._dsGiaoDich.map(_itemGiaoDich),
        ],
      ),
    );
  }

  Widget _itemGiaoDich(Map<String, dynamic> data) {
    final loai = data['loai']?.toString() ?? '';
    final moTa = data['moTa']?.toString() ?? '';
    final soTien = data['soTien'] is num ? data['soTien'] as num : 0;
    final createdAt = data['createdAt'];

    String ngay = 'Đang cập nhật';
    if (createdAt is Timestamp) {
      final d = createdAt.toDate();
      final gio = d.hour.toString().padLeft(2, '0');
      final phut = d.minute.toString().padLeft(2, '0');
      ngay =
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} $gio:$phut';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xfff8fafc),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xffe2e8f0)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _mauLoai(loai).withOpacity(0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(_iconLoai(loai), color: _mauLoai(loai)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tenLoai(loai),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Color(0xff0f172a),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  moTa,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xff64748b),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  ngay,
                  style: const TextStyle(
                    color: Color(0xff94a3b8),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _dinhDangTien(soTien),
            textAlign: TextAlign.right,
            style: TextStyle(
              color: _mauLoai(loai),
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _manHinhChuaDangNhap() {
    return Scaffold(
      backgroundColor: const Color(0xff0f172a),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xff0f172a),
              Color(0xff1d4ed8),
              Color(0xfff8fafc),
            ],
          ),
        ),
        child: Center(
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.14),
                  blurRadius: 28,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_person_rounded,
                  size: 72,
                  color: Color(0xff2563eb),
                ),
                SizedBox(height: 16),
                Text(
                  'Bạn chưa đăng nhập',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Color(0xff0f172a),
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Hãy đăng nhập hoặc đăng ký ở tab Bài 5.1 trước. Sau đó quay lại Bài 6 để sử dụng ví điện tử.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xff64748b),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _manHinhDangTai() {
    return const Scaffold(
      backgroundColor: Color(0xfff1f5f9),
      body: Center(
        child: CircularProgressIndicator(
          color: Color(0xff2563eb),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return _manHinhChuaDangNhap();
    }

    if (_dangTai) {
      return _manHinhDangTai();
    }

    return Scaffold(
      backgroundColor: const Color(0xfff1f5f9),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _taiDuLieu,
          color: const Color(0xff2563eb),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (_dangXuLy)
                const LinearProgressIndicator(
                  color: Color(0xff2563eb),
                  backgroundColor: Color(0xffdbeafe),
                ),
              _buildTopBar(),
              _buildThongBao(),
              _buildHeader(),
              _buildNutChucNang(),
              _buildFormDangChon(),
              _buildThongKe(),
              _buildLichSu(),
            ],
          ),
        ),
      ),
    );
  }
}