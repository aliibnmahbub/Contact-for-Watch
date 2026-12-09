import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/contact_service.dart';

class SaveContactScreen extends StatefulWidget {
  final WatchContact? existingContact;

  const SaveContactScreen({
    super.key,
    this.existingContact,
  });

  @override
  State<SaveContactScreen> createState() => _SaveContactScreenState();
}

class _SaveContactScreenState extends State<SaveContactScreen> {
  final _nameController = TextEditingController();
  final _nameFocus = FocusNode();
  final ValueNotifier<String> _phoneNotifier = ValueNotifier<String>('');
  bool _isSaving = false;

  bool get _isEditing => widget.existingContact != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _nameController.text = widget.existingContact!.name;
      _phoneNotifier.value = widget.existingContact!.phone;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocus.dispose();
    _phoneNotifier.dispose();
    super.dispose();
  }

  void _appendDigit(String digit) {
    HapticFeedback.selectionClick();
    _phoneNotifier.value = '${_phoneNotifier.value}$digit';
  }

  void _backspace() {
    HapticFeedback.selectionClick();
    final current = _phoneNotifier.value;
    if (current.isNotEmpty) {
      _phoneNotifier.value = current.substring(0, current.length - 1);
    }
  }

  void _clearNumber() {
    HapticFeedback.mediumImpact();
    _phoneNotifier.value = '';
  }

  Future<void> _save() async {
    _nameFocus.unfocus();
    final name = _nameController.text.trim();
    final phone = _phoneNotifier.value.trim();

    if (name.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name & Number required'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    bool ok;
    if (_isEditing) {
      ok = await ContactService.updateContact(
        widget.existingContact!,
        name,
        phone,
      );
    } else {
      ok = await ContactService.saveNewContact(name, phone);
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save')),
      );
    }
  }

  /// 0ms ইনস্ট্যান্ট রেসপন্স বাটন (আঙুল ছোঁয়ার সাথে সাথেই কাজ করবে)
  Widget _fastKey(String label, {VoidCallback? onDown, VoidCallback? onLong}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) {
            if (onDown != null) {
              onDown();
            } else {
              _appendDigit(label);
            }
          },
          child: GestureDetector(
            onLongPress: onLong,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1F1F1F),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: label == 'BACK'
                  ? const Icon(
                      Icons.backspace_outlined,
                      size: 18,
                      color: Colors.white70,
                    )
                  : Text(
                      label,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 50;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
          child: Column(
            children: [
              // উপরের হেডার ও Save বাটন
              SizedBox(
                height: 36,
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(Icons.arrow_back, size: 18),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        _isEditing ? 'Edit' : 'New Contact',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: const Size(54, 30),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Save',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 4),

              // নাম লেখার বক্স
              SizedBox(
                height: 38,
                child: TextField(
                  controller: _nameController,
                  focusNode: _nameFocus,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _nameFocus.unfocus(),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Enter Name',
                    hintStyle: const TextStyle(fontSize: 12, color: Colors.white38),
                    prefixIcon: const Icon(Icons.person, size: 16),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    filled: true,
                    fillColor: const Color(0xFF161616),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 4),

              // নাম্বার দেখানোর বক্স (ক্লিক করলে কীবোর্ড বন্ধ হয়ে ফাস্ট কী-প্যাড আসবে)
              GestureDetector(
                onTap: () => _nameFocus.unfocus(),
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF161616),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: keyboardOpen
                          ? Colors.white12
                          : Colors.green.shade700,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.phone, size: 16, color: Colors.white70),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ValueListenableBuilder<String>(
                          valueListenable: _phoneNotifier,
                          builder: (context, number, child) {
                            return Text(
                              number.isEmpty ? 'Tap digits below' : number,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: number.isEmpty
                                    ? Colors.white38
                                    : Colors.white,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 4),

              // কীবোর্ড বন্ধ থাকলে আমাদের সুপার-ফাস্ট 0ms নাম্বার কী-প্যাড দেখাবে
              if (!keyboardOpen)
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            _fastKey('1'),
                            _fastKey('2'),
                            _fastKey('3'),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            _fastKey('4'),
                            _fastKey('5'),
                            _fastKey('6'),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            _fastKey('7'),
                            _fastKey('8'),
                            _fastKey('9'),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            _fastKey('+'),
                            _fastKey('0'),
                            _fastKey(
                              'BACK',
                              onDown: _backspace,
                              onLong: _clearNumber,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}