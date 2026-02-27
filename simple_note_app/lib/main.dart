import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SmartNoteApp());
}

// ==========================================
// 1. CLASS LƯU NÉT VẼ TAY
// ==========================================
class DrawnPoint {
  final Offset? offset;
  final double strokeWidth;
  final int colorValue;
  final bool isHighlighter;
  final bool isSquare;

  DrawnPoint({
    this.offset,
    this.strokeWidth = 3.0,
    this.colorValue = 0xFF000000,
    this.isHighlighter = false,
    this.isSquare = false,
  });
}

// ==========================================
// 2. MODEL DỮ LIỆU GHI CHÚ
// ==========================================
class Note {
  String id;
  String title;
  String content;
  int colorValue;
  List<String> images;
  List<String> files;
  List<DrawnPoint> drawingPoints;
  DateTime timestamp;

  Note({
    required this.id,
    required this.title,
    required this.content,
    this.colorValue = 0xFFFFFFFF,
    this.images = const [],
    this.files = const [],
    this.drawingPoints = const [],
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'colorValue': colorValue,
      'images': images,
      'files': files,
      'timestamp': timestamp.toIso8601String(),
      'drawingPoints': drawingPoints
          .map(
            (p) => p.offset == null
                ? 'null'
                : '${p.offset!.dx},${p.offset!.dy},${p.strokeWidth},${p.colorValue},${p.isHighlighter},${p.isSquare}',
          )
          .toList(),
    };
  }

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'],
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      colorValue: json['colorValue'] ?? 0xFFFFFFFF,
      images: List<String>.from(json['images'] ?? []),
      files: List<String>.from(json['files'] ?? []),
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      drawingPoints: (json['drawingPoints'] as List<dynamic>? ?? []).map((p) {
        if (p == 'null') return DrawnPoint(offset: null);
        final parts = p.toString().split(',');
        return DrawnPoint(
          offset: Offset(double.parse(parts[0]), double.parse(parts[1])),
          strokeWidth: parts.length > 2 ? double.parse(parts[2]) : 3.0,
          colorValue: parts.length > 3 ? int.parse(parts[3]) : 0xFF000000,
          isHighlighter: parts.length > 4 ? parts[4] == 'true' : false,
          isSquare: parts.length > 5 ? parts[5] == 'true' : false,
        );
      }).toList(),
    );
  }
}

// ==========================================
// 3. MAIN APP
// ==========================================
class SmartNoteApp extends StatefulWidget {
  const SmartNoteApp({super.key});
  @override
  State<SmartNoteApp> createState() => _SmartNoteAppState();
}

class _SmartNoteAppState extends State<SmartNoteApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Note',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.grey.shade100,
      ),
      home: const HomeScreen(),
    );
  }
}

// ==========================================
// 4. MÀN HÌNH CHÍNH
// ==========================================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Note> _allNotes = [];
  String _searchQuery = '';
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final String? notesString = prefs.getString('my_saved_notes');
    if (notesString != null)
      setState(
        () => _allNotes = (jsonDecode(notesString) as List<dynamic>)
            .map((item) => Note.fromJson(item))
            .toList(),
      );
  }

  Future<void> _saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'my_saved_notes',
      jsonEncode(_allNotes.map((n) => n.toJson()).toList()),
    );
  }

  List<Note> get _filteredNotes {
    if (_searchQuery.isEmpty) return _allNotes;
    return _allNotes
        .where(
          (note) =>
              note.title.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();
  }

  Future<void> _navigateAndDisplayNote([Note? noteToEdit]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NoteEditorScreen(note: noteToEdit),
      ),
    );

    if (result != null && result is Note) {
      setState(() {
        if (noteToEdit != null) {
          final index = _allNotes.indexWhere((n) => n.id == noteToEdit.id);
          if (index != -1) _allNotes[index] = result;
        } else {
          _allNotes.insert(0, result);
        }
      });
      await _saveNotes();
    }
  }

  Future<bool?> _confirmDelete(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: const Text('Bạn có chắc chắn muốn xóa ghi chú này không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y $h:$min';
  }

  Widget _buildMasonryGrid(List<Note> notes) {
    List<Widget> leftColumn = [];
    List<Widget> rightColumn = [];

    for (int i = 0; i < notes.length; i++) {
      final card = _buildDismissibleNoteCard(notes[i]);
      if (i % 2 == 0) {
        leftColumn.add(card);
      } else {
        rightColumn.add(card);
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Column(children: leftColumn)),
          Expanded(child: Column(children: rightColumn)),
        ],
      ),
    );
  }

  Widget _buildDismissibleNoteCard(Note note) {
    return Dismissible(
      key: Key(note.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) => _confirmDelete(context),
      onDismissed: (direction) {
        setState(() => _allNotes.removeWhere((n) => n.id == note.id));
        _saveNotes();
      },
      background: Container(
        margin: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_sweep, color: Colors.white, size: 32),
      ),
      child: Card(
        margin: const EdgeInsets.all(6),
        color: Color(note.colorValue),
        elevation: 3,
        shadowColor: Colors.black26,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _navigateAndDisplayNote(note),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  note.title.isNotEmpty ? note.title : 'Chưa có tiêu đề',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                if (note.content.isNotEmpty)
                  Text(
                    note.content,
                    style: const TextStyle(color: Colors.black54, fontSize: 14),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),

                if (note.images.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: kIsWeb
                        ? Image.network(
                            note.images.first,
                            height: 100,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          )
                        : Image.file(
                            File(note.images.first),
                            height: 100,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                  ),
                ],

                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Text(
                    _formatDateTime(note.timestamp),
                    style: const TextStyle(
                      color: Colors.black38,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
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
    final notes = _filteredNotes;

    return Scaffold(
      appBar: AppBar(
        // ĐÃ CẬP NHẬT TÊN VÀ MÃ SINH VIÊN CỦA BẠN
        title: const Text(
          'Smart Note - Nguyễn Tài Tân - 2351160550',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Tìm kiếm theo tiêu đề...',
                prefixIcon: const Icon(Icons.search, color: Colors.teal),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey.shade200,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),

          Expanded(
            child: notes.isEmpty
                ? Opacity(
                    opacity: 0.5,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.network(
                          'https://cdn-icons-png.flaticon.com/512/7514/7514194.png',
                          height: 100,
                          width: 100,
                          errorBuilder: (c, e, s) =>
                              const Icon(Icons.note_alt_outlined, size: 100),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Bạn chưa có ghi chú nào,\nhãy tạo mới nhé!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  )
                : _buildMasonryGrid(notes),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () => _navigateAndDisplayNote(),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }
}

// ==========================================
// 5. MÀN HÌNH SOẠN THẢO
// ==========================================
class NoteEditorScreen extends StatefulWidget {
  final Note? note;
  const NoteEditorScreen({super.key, this.note});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  int _selectedNoteColor = 0xFFFFFFFF;

  List<String> _images = [];
  List<String> _files = [];
  List<DrawnPoint> _drawingPoints = [];
  bool _showDrawingPad = false;

  double _penWidth = 3.0;
  int _penColor = 0xFF000000;
  bool _isHighlighter = false;
  bool _isSquarePen = false;

  final List<int> _noteColors = [
    0xFFFFFFFF,
    0xFFFFCDD2,
    0xFFC8E6C9,
    0xFFBBDEFB,
    0xFFFFF9C4,
    0xFFE1BEE7,
  ];
  final List<int> _penColors = [
    0xFF000000,
    0xFFF44336,
    0xFF4CAF50,
    0xFF2196F3,
    0xFFFFEB3B,
    0xFFFFFFFF,
  ];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController = TextEditingController(
      text: widget.note?.content ?? '',
    );
    if (widget.note != null) {
      _selectedNoteColor = widget.note!.colorValue;
      _images = List.from(widget.note!.images);
      _files = List.from(widget.note!.files);
      _drawingPoints = List.from(widget.note!.drawingPoints);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final ImagePicker picker = ImagePicker();
    final List<XFile> pickedImages = await picker.pickMultiImage();
    if (pickedImages.isNotEmpty)
      setState(() => _images.addAll(pickedImages.map((img) => img.path)));
  }

  Future<void> _pickFiles() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
    );
    if (result != null) {
      setState(() {
        for (var file in result.files) {
          if (kIsWeb)
            _files.add(file.name);
          else if (file.path != null)
            _files.add(file.path!);
        }
      });
    }
  }

  void _autoSaveAndPop() {
    if (_isSaving) return;
    _isSaving = true;

    if (_titleController.text.trim().isEmpty &&
        _contentController.text.trim().isEmpty &&
        _images.isEmpty &&
        _files.isEmpty &&
        _drawingPoints.isEmpty) {
      Navigator.of(context).pop();
      return;
    }

    final newNote = Note(
      id: widget.note?.id ?? DateTime.now().toString(),
      title: _titleController.text.trim(),
      content: _contentController.text,
      colorValue: _selectedNoteColor,
      images: _images,
      files: _files,
      drawingPoints: _drawingPoints,
      timestamp: DateTime.now(),
    );

    Navigator.of(context).pop(newNote);
  }

  Widget _buildEditorImage(String path) {
    return kIsWeb
        ? Image.network(path, width: 100, height: 100, fit: BoxFit.cover)
        : Image.file(File(path), width: 100, height: 100, fit: BoxFit.cover);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        _autoSaveAndPop();
      },
      child: Scaffold(
        backgroundColor: Color(_selectedNoteColor),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black87),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _autoSaveAndPop(),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.color_lens_outlined),
              onPressed: () => _showColorPickerBottomSheet(context),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _titleController,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
                decoration: const InputDecoration(
                  hintText: 'Tiêu đề',
                  border: InputBorder.none,
                ),
              ),

              TextField(
                controller: _contentController,
                minLines: 1,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                style: const TextStyle(fontSize: 18, height: 1.6),
                decoration: const InputDecoration(
                  hintText: 'Bắt đầu nhập nội dung...',
                  border: InputBorder.none,
                ),
              ),
              const SizedBox(height: 32),

              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.image, size: 18),
                    label: const Text('Ảnh'),
                    onPressed: _pickImages,
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.attach_file, size: 18),
                    label: const Text('File'),
                    onPressed: _pickFiles,
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.draw, size: 18),
                    label: const Text('Vẽ tay'),
                    onPressed: () =>
                        setState(() => _showDrawingPad = !_showDrawingPad),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              if (_showDrawingPad) ...[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white70,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.circle, size: 8),
                                color: _penWidth == 3.0
                                    ? Colors.teal
                                    : Colors.black45,
                                onPressed: () =>
                                    setState(() => _penWidth = 3.0),
                              ),
                              IconButton(
                                icon: const Icon(Icons.circle, size: 14),
                                color: _penWidth == 6.0
                                    ? Colors.teal
                                    : Colors.black45,
                                onPressed: () =>
                                    setState(() => _penWidth = 6.0),
                              ),
                              IconButton(
                                icon: const Icon(Icons.circle, size: 20),
                                color: _penWidth == 12.0
                                    ? Colors.teal
                                    : Colors.black45,
                                onPressed: () =>
                                    setState(() => _penWidth = 12.0),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: Icon(
                                  Icons.format_paint,
                                  color: _isHighlighter
                                      ? Colors.teal
                                      : Colors.black45,
                                ),
                                onPressed: () => setState(
                                  () => _isHighlighter = !_isHighlighter,
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  _isSquarePen
                                      ? Icons.check_box_outline_blank
                                      : Icons.radio_button_unchecked,
                                  color: Colors.teal,
                                ),
                                onPressed: () => setState(
                                  () => _isSquarePen = !_isSquarePen,
                                ),
                              ),
                              TextButton(
                                child: const Text(
                                  'Xóa',
                                  style: TextStyle(color: Colors.red),
                                ),
                                onPressed: () =>
                                    setState(() => _drawingPoints.clear()),
                              ),
                            ],
                          ),
                        ],
                      ),
                      SizedBox(
                        height: 24,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _penColors.length,
                          itemBuilder: (context, index) => GestureDetector(
                            onTap: () =>
                                setState(() => _penColor = _penColors[index]),
                            child: Container(
                              margin: const EdgeInsets.only(right: 12),
                              width: 24,
                              decoration: BoxDecoration(
                                color: Color(_penColors[index]),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _penColor == _penColors[index]
                                      ? Colors.teal
                                      : Colors.black26,
                                  width: _penColor == _penColors[index] ? 2 : 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 300,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.black26),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: GestureDetector(
                    onPanUpdate: (details) => setState(
                      () => _drawingPoints.add(
                        DrawnPoint(
                          offset: details.localPosition,
                          strokeWidth: _penWidth,
                          colorValue: _penColor,
                          isHighlighter: _isHighlighter,
                          isSquare: _isSquarePen,
                        ),
                      ),
                    ),
                    onPanEnd: (details) => setState(
                      () => _drawingPoints.add(DrawnPoint(offset: null)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CustomPaint(
                        painter: DrawingPainter(_drawingPoints),
                        size: Size.infinite,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],

              if (_images.isNotEmpty)
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _images
                      .asMap()
                      .entries
                      .map(
                        (e) => Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: _buildEditorImage(e.value),
                              ),
                            ),
                            Positioned(
                              top: -10,
                              right: -10,
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.cancel,
                                    color: Colors.redAccent,
                                    size: 24,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () =>
                                      setState(() => _images.removeAt(e.key)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                      .toList(),
                ),

              const SizedBox(height: 24),
              if (_files.isNotEmpty)
                Column(
                  children: _files
                      .asMap()
                      .entries
                      .map(
                        (e) => Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          color: Colors.white,
                          elevation: 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            leading: const Icon(
                              Icons.insert_drive_file,
                              color: Colors.blueAccent,
                            ),
                            title: Text(
                              e.value.split('/').last,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () =>
                                  setState(() => _files.removeAt(e.key)),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showColorPickerBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        height: 120,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Màu nền',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _noteColors.length,
                itemBuilder: (context, index) => GestureDetector(
                  onTap: () {
                    setState(() => _selectedNoteColor = _noteColors[index]);
                    Navigator.pop(context);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    width: 40,
                    decoration: BoxDecoration(
                      color: Color(_noteColors[index]),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black12, width: 1),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 6. BỘ CÔNG CỤ VẼ TAY
// ==========================================
class DrawingPainter extends CustomPainter {
  final List<DrawnPoint> points;
  DrawingPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < points.length - 1; i++) {
      if (points[i].offset != null && points[i + 1].offset != null) {
        final paint = Paint()
          ..color = points[i].isHighlighter
              ? Color(points[i].colorValue).withOpacity(0.3)
              : Color(points[i].colorValue)
          ..strokeCap = points[i].isSquare ? StrokeCap.square : StrokeCap.round
          ..strokeWidth = points[i].strokeWidth;
        canvas.drawLine(points[i].offset!, points[i + 1].offset!, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
