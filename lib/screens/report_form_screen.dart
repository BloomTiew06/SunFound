import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/claim_question.dart';
import '../models/item_report.dart';
import '../providers/auth_provider.dart';
import '../providers/report_provider.dart';
import '../services/image_storage_service.dart';
import '../services/report_image_service.dart';
import '../theme/app_colors.dart';
import '../widgets/app_text_field.dart';
import '../widgets/avatar_button.dart';
import '../widgets/report_image.dart';
import '../widgets/segmented_pill.dart';

/// One photo in the form's photo strip: either a path already stored on
/// the report (an `asset:` sample or a Supabase Storage URL), or a photo
/// the user just picked that still needs to be uploaded on submit.
///
/// Keeping both kinds in a single list is what lets the strip show the
/// cover-first order while only uploading photos that are actually new.
class _PickedPhoto {
  final String? existingPath;
  final XFile? file;

  const _PickedPhoto.existing(String path) : existingPath = path, file = null;

  const _PickedPhoto.picked(XFile pickedFile)
    : existingPath = null,
      file = pickedFile;

  bool get isNew => file != null;
}

/// Report form used for BOTH create and edit (FR-09, FR-11), matching
/// the Figma "Report an Item" / "Edit Report" frames: Lost/Found
/// segmented pill, a photo block on a lavender card, labelled outlined
/// fields, a blue Submit / Save Changes button and (in edit mode) a
/// soft-red Delete Report button. All fields are validated (FR-10).
class ReportFormScreen extends StatefulWidget {
  /// Report being edited, or null for create mode.
  final ItemReport? existing;

  /// Called after a successful save when the form is embedded as the
  /// Report tab (returns the user to the Home tab).
  final VoidCallback? onSaved;

  const ReportFormScreen({super.key, this.existing, this.onSaved});

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

  ReportStatus _status = ReportStatus.lost;
  String _category = kReportCategories.first;
  String _location = kCampusLocations.first;
  String? _colour;
  DateTime _itemDate = DateTime.now();

  /// All photos for this report; the first is the cover image and the rest
  /// are stored in `report_images` (up to 5 in total). Each entry is either
  /// an already-stored path or a freshly-picked, not-yet-uploaded photo.
  final List<_PickedPhoto> _images = [];
  bool _isResolved = false;

  static const int _maxImages = 5;
  final List<ClaimQuestion> _questions = [];
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _titleCtrl.text = existing.title;
      _descriptionCtrl.text = existing.description;
      _status = existing.status;
      // Fall back to the first option when older data used a value that is
      // no longer in the predefined lists.
      _category = kReportCategories.contains(existing.category)
          ? existing.category
          : kReportCategories.first;
      _location = kCampusLocations.contains(existing.location)
          ? existing.location
          : kCampusLocations.first;
      _colour = kItemColours.contains(existing.colour) ? existing.colour : null;
      _itemDate = existing.itemDate;
      _isResolved = existing.isResolved;
      _loadExistingQuestions(existing.id!);
      _loadExistingImages(existing);
    }
  }

  Future<void> _loadExistingQuestions(int reportId) async {
    final questions = await context.read<ReportProvider>().questionsFor(
      reportId,
    );
    if (!mounted) return;
    setState(() => _questions.addAll(questions));
  }

  Future<void> _loadExistingImages(ItemReport existing) async {
    final gallery = await ReportImageService().galleryFor(
      existing.id!,
      existing.imagePath,
    );
    if (!mounted) return;
    setState(() {
      _images
        ..clear()
        ..addAll(gallery.map(_PickedPhoto.existing));
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  int get _remainingSlots => _maxImages - _images.length;

  /// Adds one photo from the camera, or several from the gallery, up to
  /// the five-image limit.
  Future<void> _pickImage(ImageSource source, {bool multiple = false}) async {
    try {
      final picker = ImagePicker();
      final picked = <_PickedPhoto>[];
      if (multiple) {
        final files = await picker.pickMultiImage(
          maxWidth: 1600,
          imageQuality: 85,
        );
        picked.addAll(files.map(_PickedPhoto.picked));
      } else {
        final file = await picker.pickImage(
          source: source,
          maxWidth: 1600,
          imageQuality: 85,
        );
        // A cancelled picker returns null; the form keeps its state.
        if (file != null) picked.add(_PickedPhoto.picked(file));
      }
      if (picked.isEmpty || !mounted) return;
      final overflow = picked.length > _remainingSlots;
      setState(() => _images.addAll(picked.take(_remainingSlots)));
      if (overflow) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A report can have at most 5 photos')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the image picker')),
      );
    }
  }

  void _chooseImageSource() {
    if (_remainingSlots <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A report can have at most 5 photos')),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              subtitle: const Text('You can select more than one'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage(ImageSource.gallery, multiple: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage(ImageSource.camera);
              },
            ),
            if (_images.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Remove all photos'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  setState(_images.clear);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _itemDate.isAfter(now) ? now : _itemDate,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now, // the item date can never be in the future (FR-10)
    );
    if (picked == null || !mounted) return;
    setState(() => _itemDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    // Require an image when submitting a Found Item report
    if (_status == ReportStatus.found && _images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload at least one image for a found item.'),
        ),
      );
      return;
    }
    final user = context.read<AuthProvider>().user!;
    final reports = context.read<ReportProvider>();
    setState(() => _saving = true);
    try {
      // Upload freshly picked photos to Supabase Storage and keep their
      // public URLs; already-stored paths (bundled `asset:` samples or
      // earlier uploads) are kept as-is and never re-uploaded.
      final storage = ImageStorageService();
      final saved = <String>[];
      for (final image in _images) {
        saved.add(
          image.isNew
              ? await storage.uploadImage(image.file!)
              : image.existingPath!,
        );
      }
      final imagePath = saved.isEmpty ? null : saved.first;
      debugPrint('Saved image path: $imagePath');
      final extraImages = saved.skip(1).toList();

      final now = DateTime.now();
      final questions = _status == ReportStatus.found
          ? _questions
          : <ClaimQuestion>[];
      if (_isEdit) {
        final updated = widget.existing!.copyWith(
          title: _titleCtrl.text.trim(),
          description: _descriptionCtrl.text.trim(),
          category: _category,
          status: _status,
          itemDate: _itemDate,
          location: _location,
          colour: _colour,
          imagePath: imagePath,
          clearImage: imagePath == null,
          lifecycle: _isResolved
              ? ReportLifecycle.returned
              : (widget.existing!.lifecycle.isResolved
                    ? ReportLifecycle.active
                    : widget.existing!.lifecycle),
          updatedAt: now,
        );
        await reports.updateReport(updated, questions: questions);
        await ReportImageService().replaceAll(updated.id!, extraImages);
      } else {
        final draft = ItemReport(
          userId: user.id!,
          title: _titleCtrl.text.trim(),
          description: _descriptionCtrl.text.trim(),
          category: _category,
          status: _status,
          itemDate: _itemDate,
          location: _location,
          colour: _colour,
          imagePath: imagePath,
          createdAt: now,
          updatedAt: now,
        );
        await reports.addReport(
          draft,
          questions: questions,
          extraImages: extraImages,
        );
      }

      if (!mounted) return; // guard against disposed context (BUG-01 fix)
      if (_isEdit) {
        Navigator.pop(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Changes saved')));
      } else {
        _resetForm();
        await _showSubmittedDialog();
        widget.onSaved?.call();
      }
    } catch (e, stack) {
      debugPrint('SAVE ERROR: $e');
      debugPrint('$stack');

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    /*catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong while saving')),
      );
    }*/
    finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _resetForm() {
    _formKey.currentState!.reset();
    _titleCtrl.clear();
    _descriptionCtrl.clear();
    setState(() {
      _status = ReportStatus.lost;
      _category = kReportCategories.first;
      _location = kCampusLocations.first;
      _colour = null;
      _itemDate = DateTime.now();
      _images.clear();
      _isResolved = false;
      _questions.clear();
    });
  }

  /// "Report Submitted!" confirmation, per the Figma success frame.
  Future<void> _showSubmittedDialog() {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Container(
          width: 84,
          height: 84,
          decoration: const BoxDecoration(
            color: AppColors.success,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 52),
        ),
        title: const Text('Report Submitted!'),
        content: const Text(
          'Thank you for helping others. Your report has been posted '
          'successfully.',
          textAlign: TextAlign.center,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final report = widget.existing!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete report?'),
        content: Text(
          '"${report.title}" will be permanently removed. '
          'This cannot be undone.',
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<ReportProvider>().deleteReport(report);
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Report deleted')));
  }

  Future<void> _addQuestion() async {
    final question = await showDialog<ClaimQuestion>(
      context: context,
      builder: (_) => const _QuestionDialog(),
    );
    if (question == null || !mounted) return;
    setState(() => _questions.add(question));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: _isEdit,
        title: Text(_isEdit ? 'Edit Report' : 'Report an Item'),
        actions: const [AvatarButton()],
      ),
      body: SafeArea(
        // Scrollable so the keyboard never overflows the layout (BUG-04 fix).
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedPill(
                  labels: const ['Lost', 'Found'],
                  selectedIndex: _status == ReportStatus.lost ? 0 : 1,
                  onChanged: (i) => setState(
                    () => _status = i == 0
                        ? ReportStatus.lost
                        : ReportStatus.found,
                  ),
                ),
                const SizedBox(height: 18),
                _PhotoBlock(
                  images: _images,
                  isEdit: _isEdit,
                  isLost: _status == ReportStatus.lost,
                  onPick: _chooseImageSource,
                  onRemoveAt: (i) => setState(() => _images.removeAt(i)),
                ),
                const SizedBox(height: 18),
                AppTextField(
                  controller: _titleCtrl,
                  label: 'Name',
                  hint: 'e.g. Airpods',
                  maxLength: 60,
                  validator: (v) => (v == null || v.trim().length < 3)
                      ? 'Please enter a name of at least 3 characters'
                      : null,
                ),
                // Campus location picker — predefined places instead of
                // free text, so filtering and matching stay consistent.
                _LabeledField(
                  label: 'Location',
                  child: DropdownButtonFormField<String>(
                    initialValue: _location,
                    isExpanded: true,
                    items: [
                      for (final location in kCampusLocations)
                        DropdownMenuItem(
                          value: location,
                          child: Text(location),
                        ),
                    ],
                    onChanged: (v) => setState(() => _location = v!),
                  ),
                ),
                _LabeledField(
                  label: 'Colour (optional)',
                  child: DropdownButtonFormField<String?>(
                    initialValue: _colour,
                    isExpanded: true,
                    hint: const Text('Select a colour'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Not specified'),
                      ),
                      for (final colour in kItemColours)
                        DropdownMenuItem<String?>(
                          value: colour,
                          child: Text(colour),
                        ),
                    ],
                    onChanged: (v) => setState(() => _colour = v),
                  ),
                ),
                _LabeledField(
                  label: 'Category',
                  child: DropdownButtonFormField<String>(
                    initialValue: _category,
                    items: [
                      for (final category in kReportCategories)
                        DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ),
                    ],
                    onChanged: (v) => setState(() => _category = v!),
                  ),
                ),
                _LabeledField(
                  label:
                      'Date ${_status == ReportStatus.lost ? "lost" : "found"}',
                  child: InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        suffixIcon: Icon(
                          Icons.event_outlined,
                          color: AppColors.textGrey,
                          size: 20,
                        ),
                      ),
                      child: Text(
                        DateFormat('MMMM d, yyyy').format(_itemDate),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                ),
                AppTextField(
                  controller: _descriptionCtrl,
                  label: 'Anything else?',
                  hint: 'Describe your item.',
                  maxLines: 3,
                  validator: (v) => (v == null || v.trim().length < 10)
                      ? 'Please describe the item (at least 10 characters)'
                      : null,
                ),
                if (_status == ReportStatus.found) ...[
                  _QuestionsSection(
                    questions: _questions,
                    onAdd: _questions.length < 3 ? _addQuestion : null,
                    onRemove: (i) => setState(() => _questions.removeAt(i)),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_isEdit)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Item recovered (mark as resolved)',
                      style: TextStyle(fontSize: 14),
                    ),
                    value: _isResolved,
                    onChanged: (v) => setState(() => _isResolved = v),
                  ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: Text(_isEdit ? 'Save Changes' : 'Submit'),
                ),
                if (_isEdit) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: Material(
                      color: AppColors.dangerSoft,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: _saving ? null : _confirmDelete,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.danger.withValues(alpha: 0.5),
                            ),
                          ),
                          child: const Text(
                            'Delete Report',
                            style: TextStyle(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Label above an arbitrary form control, matching [AppTextField].
class _LabeledField extends StatelessWidget {
  final String label;
  final Widget child;

  const _LabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

/// Photo block per the Figma frames: lavender rounded square (photo or
/// placeholder icon), bold "Insert/Change photo here", helper text and
/// a small blue button.
class _PhotoBlock extends StatelessWidget {
  final List<_PickedPhoto> images;
  final bool isEdit;
  final bool isLost;
  final VoidCallback onPick;
  final void Function(int index) onRemoveAt;

  const _PhotoBlock({
    required this.images,
    required this.isEdit,
    required this.isLost,
    required this.onPick,
    required this.onRemoveAt,
  });

  @override
  Widget build(BuildContext context) {
    final hasImages = images.isNotEmpty;
    return Column(
      children: [
        if (!hasImages)
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              color: AppColors.imageSurface,
              borderRadius: BorderRadius.circular(24),
            ),
            clipBehavior: Clip.antiAlias,
            child: const Icon(
              Icons.image_outlined,
              color: Color(0xFFB8C6E4),
              size: 40,
            ),
          )
        else
          // Thumbnail strip: first photo is the cover, each can be removed.
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              shrinkWrap: true,
              itemCount: images.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) => _Thumb(
                photo: images[i],
                isCover: i == 0,
                onRemove: () => onRemoveAt(i),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          hasImages || isEdit ? 'Change photo here' : 'Insert Photo here',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          //kIsWeb
          //? 'Photos are available on the Android app'
          hasImages
              ? '${images.length} of 5 photos — the first is the cover'
              : 'Add up to 5 images for the item '
                    "you're ${isLost ? 'looking for' : 'reporting'}",
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textGrey, fontSize: 13),
        ),
        const SizedBox(height: 10),
        //if (!kIsWeb)
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          onPressed: onPick,
          child: Text(hasImages ? 'Add Photo' : 'Insert Photo'),
        ),
      ],
    );
  }
}

/// Previews a freshly-picked, not-yet-uploaded photo. Reading bytes via
/// [XFile.readAsBytes] and drawing them with [Image.memory] works the same
/// way on Android, iOS and Web (including `blob:` URLs), so this is the
/// only preview path new picks ever need.
class _NewPhotoThumb extends StatefulWidget {
  final XFile file;

  const _NewPhotoThumb({required this.file});

  @override
  State<_NewPhotoThumb> createState() => _NewPhotoThumbState();
}

class _NewPhotoThumbState extends State<_NewPhotoThumb> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = widget.file.readAsBytes();
  }

  @override
  void didUpdateWidget(_NewPhotoThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file.path != widget.file.path) {
      _bytes = widget.file.readAsBytes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) {
          return Container(
            color: AppColors.imageSurface,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        return Image.memory(data, fit: BoxFit.cover);
      },
    );
  }
}

/// One thumbnail in the report form's photo strip.
class _Thumb extends StatelessWidget {
  final _PickedPhoto photo;
  final bool isCover;
  final VoidCallback onRemove;

  const _Thumb({
    required this.photo,
    required this.isCover,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: AppColors.imageSurface,
            borderRadius: BorderRadius.circular(18),
            border: isCover
                ? Border.all(color: AppColors.primary, width: 2)
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: photo.isNew
              ? _NewPhotoThumb(file: photo.file!)
              : ReportImage(path: photo.existingPath, iconSize: 30),
        ),
        Positioned(
          top: 2,
          right: 2,
          child: InkWell(
            onTap: onRemove,
            customBorder: const CircleBorder(),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
        if (isCover)
          Positioned(
            left: 4,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Cover',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Authoring list for the optional Claim Verification questions (FR-17).
class _QuestionsSection extends StatelessWidget {
  final List<ClaimQuestion> questions;
  final VoidCallback? onAdd;
  final void Function(int index) onRemove;

  const _QuestionsSection({
    required this.questions,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ownership questions (optional, max 3)',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Ask things only the real owner would know. A claimant must '
            'answer all of them correctly before your contact e-mail is '
            'revealed.',
            style: TextStyle(fontSize: 12, color: AppColors.textGrey),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < questions.length; i++)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.quiz_outlined,
                color: AppColors.primary,
              ),
              title: Text(questions[i].question),
              subtitle: Text('Answer: ${questions[i].correctAnswer}'),
              trailing: IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.textGrey,
                ),
                onPressed: () => onRemove(i),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add question'),
              onPressed: onAdd,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog collecting one MCQ: question text, four options and the
/// index of the correct option.
class _QuestionDialog extends StatefulWidget {
  const _QuestionDialog();

  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _questionCtrl = TextEditingController();
  final _optionCtrls = List.generate(4, (_) => TextEditingController());
  int _correctIndex = 0;

  @override
  void dispose() {
    _questionCtrl.dispose();
    for (final ctrl in _optionCtrls) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      ClaimQuestion(
        reportId: 0, // real id is set when the report is saved
        question: _questionCtrl.text.trim(),
        options: [for (final ctrl in _optionCtrls) ctrl.text.trim()],
        correctIndex: _correctIndex,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add ownership question'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: _questionCtrl,
                label: 'Question',
                hint: "e.g. What colour is the wallet's strap?",
                validator: (v) => (v == null || v.trim().length < 5)
                    ? 'Please enter the question'
                    : null,
              ),
              RadioGroup<int>(
                groupValue: _correctIndex,
                onChanged: (v) => setState(() => _correctIndex = v!),
                child: Column(
                  children: [
                    for (var i = 0; i < 4; i++)
                      Row(
                        children: [
                          Radio<int>(value: i),
                          Expanded(
                            child: AppTextField(
                              controller: _optionCtrls[i],
                              label: 'Option ${String.fromCharCode(65 + i)}',
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Required'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const Text(
                'Select the radio button next to the correct answer.',
                style: TextStyle(fontSize: 12, color: AppColors.textGrey),
              ),
            ],
          ),
        ),
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: _save,
            child: const Text('Add'),
          ),
        ),
      ],
    );
  }
}
