import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class Bai53SanPhamPage extends StatelessWidget {
  const Bai53SanPhamPage({super.key});

  CollectionReference<Map<String, dynamic>> get _sanPhamRef {
    return FirebaseFirestore.instance.collection('san_pham');
  }

  String _dinhDangTien(num gia) {
    final text = gia.toStringAsFixed(0);
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return text.replaceAllMapped(reg, (match) => '${match[1]}.');
  }

  Uint8List? _base64ToBytes(String base64Text) {
    try {
      if (base64Text.trim().isEmpty) return null;
      return base64Decode(base64Text);
    } catch (_) {
      return null;
    }
  }

  Widget _buildAnhSanPham(String imageBase64) {
    final bytes = _base64ToBytes(imageBase64);

    if (bytes == null) {
      return Container(
        color: const Color(0xffeee9ff),
        child: const Icon(Icons.broken_image, color: Colors.deepPurple),
      );
    }

    return Image.memory(
      bytes,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          color: const Color(0xffeee9ff),
          child: const Icon(Icons.broken_image, color: Colors.deepPurple),
        );
      },
    );
  }

  Future<void> _xoaSanPham(
    BuildContext context,
    String id,
    String tenSanPham,
  ) async {
    final dongY = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Xóa sản phẩm'),
          content: Text('Bạn có chắc muốn xóa "$tenSanPham" không?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    if (dongY != true) return;

    try {
      await _sanPhamRef.doc(id).delete();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã xóa sản phẩm.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi xóa sản phẩm: $e')),
        );
      }
    }
  }

  Widget _manHinhChuaDangNhap() {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text('Bài 5.3 - Sản phẩm'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.lock, size: 64, color: Colors.orange),
                  SizedBox(height: 16),
                  Text(
                    'Bạn chưa đăng nhập',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Hãy đăng nhập ở tab Bài 5.1 trước, sau đó quay lại Bài 5.3 để thêm/xóa sản phẩm.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _manHinhRong(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.inventory_2_outlined,
                  size: 72,
                  color: Colors.deepPurple,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Chưa có sản phẩm',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Bấm dấu + ở góc trên để thêm sản phẩm mới.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ThemSanPhamPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm sản phẩm'),
                ),
              ],
            ),
          ),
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

    return Scaffold(
      backgroundColor: const Color(0xfff7f4ff),
      appBar: AppBar(
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text('Bài 5.3 - Products'),
        actions: [
          IconButton(
            tooltip: 'Thêm sản phẩm',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ThemSanPhamPage(),
                ),
              );
            },
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _sanPhamRef.orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Lỗi tải sản phẩm: ${snapshot.error}'),
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return _manHinhRong(context);
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();

              final tenSanPham = data['tenSanPham']?.toString() ?? '';
              final imageBase64 = data['imageBase64']?.toString() ?? '';
              final imageName = data['imageName']?.toString() ?? '';
              final gia = data['gia'] is num ? data['gia'] as num : 0;

              return Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xffe8ddff)),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 64,
                      height: 64,
                      child: _buildAnhSanPham(imageBase64),
                    ),
                  ),
                  title: Text(
                    tenSanPham,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${_dinhDangTien(gia)} VNĐ\nẢnh: $imageName',
                    style: const TextStyle(
                      color: Colors.deepPurple,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    tooltip: 'Xóa sản phẩm',
                    onPressed: () {
                      _xoaSanPham(context, doc.id, tenSanPham);
                    },
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class ThemSanPhamPage extends StatefulWidget {
  const ThemSanPhamPage({super.key});

  @override
  State<ThemSanPhamPage> createState() => _ThemSanPhamPageState();
}

class _ThemSanPhamPageState extends State<ThemSanPhamPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _tenController = TextEditingController();
  final TextEditingController _giaController = TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();

  Uint8List? _imageBytes;
  String? _imageBase64;
  String? _imageName;

  bool _dangLuu = false;
  bool _dangChonAnh = false;

  @override
  void dispose() {
    _tenController.dispose();
    _giaController.dispose();
    super.dispose();
  }

  Future<void> _chonAnhTuMayAo() async {
    setState(() {
      _dangChonAnh = true;
    });

    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 360,
        maxHeight: 360,
        imageQuality: 35,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();
      final base64Text = base64Encode(bytes);

      if (base64Text.length > 700000) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ảnh quá lớn. Hãy chọn ảnh nhỏ hơn.'),
            ),
          );
        }
        return;
      }

      setState(() {
        _imageBytes = bytes;
        _imageBase64 = base64Text;
        _imageName = image.name;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi chọn ảnh: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _dangChonAnh = false;
        });
      }
    }
  }

  double? _docGia(String value) {
    final cleaned = value.trim().replaceAll('.', '').replaceAll(',', '');
    return double.tryParse(cleaned);
  }

  Future<void> _luuSanPham() async {
    if (!_formKey.currentState!.validate()) return;

    if (_imageBase64 == null || _imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ảnh sản phẩm.')),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bạn cần đăng nhập ở Bài 5.1 trước.')),
      );
      return;
    }

    final tenSanPham = _tenController.text.trim();
    final gia = _docGia(_giaController.text);

    if (gia == null || gia <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Giá sản phẩm không hợp lệ.')),
      );
      return;
    }

    setState(() {
      _dangLuu = true;
    });

    try {
      await FirebaseFirestore.instance.collection('san_pham').add({
        'tenSanPham': tenSanPham,
        'gia': gia,
        'imageBase64': _imageBase64,
        'imageName': _imageName ?? 'anh_san_pham.jpg',
        'imageSize': _imageBytes!.length,
        'ownerUid': user.uid,
        'ownerEmail': user.email ?? '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã thêm sản phẩm.')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi thêm sản phẩm: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _dangLuu = false;
        });
      }
    }
  }

  void _dienDuLieuMau() {
    _tenController.text = 'Trek Fuel';
    _giaController.text = '4999990';
  }

  Widget _buildAnhPreview() {
    if (_imageBytes == null) {
      return Container(
        width: 140,
        height: 140,
        decoration: BoxDecoration(
          color: const Color(0xffeee9ff),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xffd8c9ff)),
        ),
        child: const Icon(
          Icons.add_photo_alternate_outlined,
          size: 60,
          color: Colors.deepPurple,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: 140,
        height: 140,
        child: Image.memory(_imageBytes!, fit: BoxFit.cover),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff7f4ff),
      appBar: AppBar(
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        title: const Text('Thêm sản phẩm'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xffe8ddff)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  _buildAnhPreview(),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: _dangChonAnh ? null : _chonAnhTuMayAo,
                      icon: const Icon(Icons.image),
                      label: Text(
                        _dangChonAnh
                            ? 'Đang mở thư viện ảnh...'
                            : 'Chọn ảnh từ máy ảo',
                      ),
                    ),
                  ),
                  if (_imageName != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Ảnh đã chọn: $_imageName',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.deepPurple,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _tenController,
                    decoration: const InputDecoration(
                      labelText: 'Tên sản phẩm',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.shopping_bag_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Vui lòng nhập tên sản phẩm';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _giaController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Giá sản phẩm',
                      hintText: 'Ví dụ: 4999990',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.attach_money),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Vui lòng nhập giá sản phẩm';
                      }
                      final gia = _docGia(value);
                      if (gia == null || gia <= 0) {
                        return 'Giá sản phẩm không hợp lệ';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _dienDuLieuMau,
                      icon: const Icon(Icons.auto_fix_high),
                      label: const Text('Điền dữ liệu mẫu'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _dangLuu ? null : _luuSanPham,
                      icon: const Icon(Icons.save),
                      label: Text(_dangLuu ? 'Đang lưu...' : 'Lưu sản phẩm'),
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
