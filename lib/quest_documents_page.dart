// lib/quest_documents_page.dart
//
// Figma: "Input your documents"
//
// Documents are copied into the application's private documents directory.
// Only metadata and relative file names are stored in SharedPreferences.
// This avoids depending on temporary picker cache paths.
//
// Supported: PDF, JPG, JPEG, PNG
// Maximum file size: 20 MB per attachment
//
// NOTE: This is local storage. Documents are not uploaded to a server.

import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';
import 'profile/profile_store.dart';
import 'quest_data.dart';

enum QuestDocumentCategory {
  academicCalendar,
  announcements,
  guidelines,
}

extension QuestDocumentCategoryLabel on QuestDocumentCategory {
  String get label {
    switch (this) {
      case QuestDocumentCategory.academicCalendar:
        return bi('Academic calendar', '학사 일정');
      case QuestDocumentCategory.announcements:
        return bi('Announcements', '공지사항');
      case QuestDocumentCategory.guidelines:
        return bi('Guidelines', '생활 안내');
    }
  }

  String get description {
    switch (this) {
      case QuestDocumentCategory.academicCalendar:
        return bi('Course registration, exams and semester dates',
            '수강신청, 시험, 학기 일정', sep: '\n');
      case QuestDocumentCategory.announcements:
        return bi('Important notices and updates from your host school',
            '학교의 중요한 공지와 소식', sep: '\n');
      case QuestDocumentCategory.guidelines:
        return bi('Orientation, dorms and daily life guides',
            '오리엔테이션, 기숙사, 생활 안내', sep: '\n');
    }
  }

  String get storageValue => name;

  static QuestDocumentCategory fromStorage(String value) {
    return QuestDocumentCategory.values.firstWhere(
          (QuestDocumentCategory item) => item.name == value,
      orElse: () => QuestDocumentCategory.guidelines,
    );
  }
}

class QuestDocument {
  final String id;
  final String originalName;
  final String storedName;
  final String category;
  final int sizeBytes;
  final DateTime addedAt;

  const QuestDocument({
    required this.id,
    required this.originalName,
    required this.storedName,
    required this.category,
    required this.sizeBytes,
    required this.addedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'originalName': originalName,
    'storedName': storedName,
    'category': category,
    'sizeBytes': sizeBytes,
    'addedAt': addedAt.toIso8601String(),
  };

  factory QuestDocument.fromJson(Map<String, dynamic> json) {
    return QuestDocument(
      id: json['id'] as String? ?? '',
      originalName: json['originalName'] as String? ?? 'Document',
      storedName: json['storedName'] as String? ?? '',
      category: json['category'] as String? ?? 'guidelines',
      sizeBytes: json['sizeBytes'] as int? ?? 0,
      addedAt: DateTime.tryParse(
        json['addedAt'] as String? ?? '',
      ) ??
          DateTime.now(),
    );
  }
}

class QuestDocumentsPage extends StatefulWidget {
  const QuestDocumentsPage({super.key});

  @override
  State<QuestDocumentsPage> createState() =>
      _QuestDocumentsPageState();
}

class _QuestDocumentsPageState extends State<QuestDocumentsPage> {
  static const int maxBytes = 20 * 1024 * 1024;

  DateTime? _returnDate;
  List<QuestDocument> _documents = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  String get _accountId => ProfileStore.instance.accountStorageId;

  String get _metadataKey => 'quest_documents_v1_$_accountId';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<Directory> _documentsDirectory() async {
    final Directory appDir = await getApplicationDocumentsDirectory();

    final Directory directory = Directory(
      '${appDir.path}/quest_documents/$_accountId',
    );

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  Future<void> _load() async {
    try {
      final SharedPreferences prefs =
      await SharedPreferences.getInstance();

      final String? raw = prefs.getString(_metadataKey);

      if (raw != null && raw.isNotEmpty) {
        final dynamic decoded = jsonDecode(raw);

        if (decoded is List) {
          _documents = decoded
              .whereType<Map>()
              .map(
                (Map item) => QuestDocument.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
              .toList();
        }
      }

      final TripSettings settings =
      await QuestStore.instance.loadSettings();

      _returnDate = settings.departureDate;
    } catch (error) {
      _error = '${bi('Could not load saved documents', '저장된 서류를 불러오지 못했어요')}: $error';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _persist() async {
    final SharedPreferences prefs =
    await SharedPreferences.getInstance();

    await prefs.setString(
      _metadataKey,
      jsonEncode(
        _documents.map((QuestDocument d) => d.toJson()).toList(),
      ),
    );
  }

  Future<void> _pickReturnDate() async {
    final DateTime today = DateUtils.dateOnly(DateTime.now());

    final DateTime? selected = await showDatePicker(
      context: context,
      initialDate: _returnDate ?? today.add(const Duration(days: 90)),
      firstDate: today,
      lastDate: DateTime(today.year + 3, today.month, today.day),
      helpText: bi('Required return date', '귀국 날짜'),
    );

    if (selected == null) return;

    setState(() {
      _returnDate = selected;
      _error = null;
    });
  }

  int get _daysUntilReturn {
    if (_returnDate == null) return 0;

    return DateUtils.dateOnly(_returnDate!)
        .difference(DateUtils.dateOnly(DateTime.now()))
        .inDays;
  }

  String _formatDate(DateTime date) {
    if (isKoreanMode) return '${date.year}년 ${date.month}월 ${date.day}일';
    return '${date.day.toString().padLeft(2, '0')} '
        '${_month(date.month)} ${date.year}';
  }

  String _month(int month) {
    const List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _addFile(QuestDocumentCategory category) async {
    setState(() => _error = null);

    try {
      final FilePickerResult? result =
      await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        allowMultiple: false,
        withData: false,
      );

      if (result == null || result.files.isEmpty) return;

      final PlatformFile picked = result.files.single;
      final String? path = picked.path;

      if (path == null) {
        setState(() {
          _error = bi('This file provider did not provide a local file path.', '이 파일의 경로를 가져올 수 없어요.', sep: '\n');
        });
        return;
      }

      final File source = File(path);

      if (!await source.exists()) {
        setState(() => _error = bi('Selected file could not be accessed.', '선택한 파일을 열 수 없어요.', sep: '\n'));
        return;
      }

      final int size = await source.length();

      if (size <= 0) {
        setState(() => _error = bi('The selected file is empty.', '선택한 파일이 비어 있어요.', sep: '\n'));
        return;
      }

      if (size > maxBytes) {
        setState(() => _error = bi('Maximum file size is 20 MB.', '파일은 최대 20MB까지 올릴 수 있어요.', sep: '\n'));
        return;
      }

      final String extension =
          picked.extension?.toLowerCase() ?? '';

      if (!['pdf', 'jpg', 'jpeg', 'png'].contains(extension)) {
        setState(() => _error = bi('Only PDF, JPG and PNG are supported.', 'PDF, JPG, PNG 파일만 올릴 수 있어요.', sep: '\n'));
        return;
      }

      final Directory destination = await _documentsDirectory();

      final String id =
          '${DateTime.now().microsecondsSinceEpoch}_${picked.name.hashCode.abs()}';

      final String safeExtension = extension.isEmpty ? 'bin' : extension;
      final String storedName = '$id.$safeExtension';

      await source.copy('${destination.path}/$storedName');

      final QuestDocument document = QuestDocument(
        id: id,
        originalName: picked.name,
        storedName: storedName,
        category: category.storageValue,
        sizeBytes: size,
        addedAt: DateTime.now(),
      );

      setState(() {
        _documents.add(document);
      });

      await _persist();
    } catch (error) {
      if (mounted) {
        setState(() => _error = '${bi('Could not attach file', '파일을 첨부하지 못했어요')}: $error');
      }
    }
  }

  Future<void> _removeFile(QuestDocument document) async {
    try {
      final Directory directory = await _documentsDirectory();
      final File file = File('${directory.path}/${document.storedName}');

      if (await file.exists()) {
        await file.delete();
      }

      setState(() {
        _documents.removeWhere((QuestDocument item) => item.id == document.id);
      });

      await _persist();
    } catch (error) {
      setState(() => _error = '${bi('Could not remove attachment', '첨부 파일을 지우지 못했어요')}: $error');
    }
  }

  Future<void> _save() async {
    if (_returnDate == null) {
      setState(() => _error = bi('Please select your return date.', '귀국 날짜를 선택해 주세요.', sep: '\n'));
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final TripSettings current =
      await QuestStore.instance.loadSettings();

      await QuestStore.instance.saveSettings(
        TripSettings(
          arrivalDate: current.arrivalDate,
          departureDate: _returnDate,
          hideCompleted: current.hideCompleted,
          hideRecommendations: current.hideRecommendations,
          hideReturnRecommendations:
          current.hideReturnRecommendations,
        ),
      );

      await _persist();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(bi('Documents and return date saved.', '서류와 귀국 날짜를 저장했어요.', sep: '\n'))),
      );

      Navigator.of(context).pop(true);
    } catch (error) {
      setState(() => _error = '${bi('Save failed', '저장하지 못했어요')}: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _categoryCard(QuestDocumentCategory category) {
    final List<QuestDocument> items = _documents
        .where((QuestDocument d) => d.category == category.storageValue)
        .toList();

    IconData icon;
    switch (category) {
      case QuestDocumentCategory.academicCalendar:
        icon = Icons.calendar_month_outlined;
      case QuestDocumentCategory.announcements:
        icon = Icons.campaign_outlined;
      case QuestDocumentCategory.guidelines:
        icon = Icons.menu_book_outlined;
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: borderGray),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Icon(icon, color: primaryBlue),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: darkText,
                        ),
                      ),
                      Text(
                        category.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: lightText,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: bi('Attach file', '파일 첨부'),
                  onPressed: () => _addFile(category),
                  icon: const Icon(
                    Icons.add_circle,
                    color: primaryBlue,
                  ),
                ),
              ],
            ),
            for (final QuestDocument document in items)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.picture_as_pdf_outlined,
                  color: primaryBlue,
                ),
                title: Text(
                  document.originalName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(_formatSize(document.sizeBytes)),
                trailing: IconButton(
                  tooltip: bi('Remove attachment', '첨부 삭제'),
                  icon: const Icon(Icons.close),
                  onPressed: () => _removeFile(document),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: Text(
          bi('Input your documents', '서류 입력하기'),
          style: const TextStyle(
            color: darkText,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              bi('Keep your return date and school documents in one place.',
                  '귀국 날짜와 학교 서류를 한곳에 모아 두세요.',
                  sep: '\n'),
              style: const TextStyle(color: lightText),
            ),
            const SizedBox(height: 4),
            Text(
              bi('You can prepare for the rest of the semester step by step.',
                  '남은 학기를 차근차근 준비할 수 있어요.',
                  sep: '\n'),
              style: const TextStyle(color: lightText),
            ),
            const SizedBox(height: 20),

            Text(
              '${bi('Return date', '귀국 날짜')} *',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
            const SizedBox(height: 8),

            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: borderGray),
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.calendar_month,
                  color: primaryBlue,
                ),
                title: Text(
                  _returnDate == null
                      ? bi('Select return date', '귀국 날짜 선택')
                      : _formatDate(_returnDate!),
                ),
                trailing: const Icon(Icons.expand_more),
                onTap: _pickReturnDate,
              ),
            ),

            if (_returnDate != null)
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(top: 8),
                decoration: BoxDecoration(
                  color: primaryBlue,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '✈ ${bi('Return preview', '귀국 미리보기')}',
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'D-${_daysUntilReturn.abs()}',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      _daysUntilReturn >= 0
                          ? bi('$_daysUntilReturn days until return',
                              '귀국까지 $_daysUntilReturn일')
                          : bi('Return date has passed', '귀국 날짜가 지났어요'),
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 24),
            Text(
              bi('School documents (optional)', '학교 서류 (선택)'),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: darkText,
              ),
            ),
            Text(
              bi('Add files from your host school.', '학교에서 받은 파일을 추가하세요.', sep: '\n'),
              style: const TextStyle(color: lightText),
            ),
            const SizedBox(height: 12),

            _categoryCard(
              QuestDocumentCategory.academicCalendar,
            ),
            _categoryCard(
              QuestDocumentCategory.announcements,
            ),
            _categoryCard(
              QuestDocumentCategory.guidelines,
            ),

            const SizedBox(height: 8),
            Text(
              bi('PDF, JPG, PNG · Up to 20 MB per file', '파일당 최대 20MB', sep: ' · '),
              style: const TextStyle(
                fontSize: 12,
                color: lightText,
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: Colors.red),
              ),
            ],

            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
                    : const Icon(Icons.check),
                label: Text(_saving ? bi('Saving…', '저장 중…') : bi('Save', '저장')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}