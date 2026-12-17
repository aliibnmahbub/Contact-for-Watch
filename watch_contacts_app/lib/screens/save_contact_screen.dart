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

  Future<void> _pasteFromClipboard() async {
    HapticFeedback.selectionClick();
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text ?? '';
    final cleaned = raw.replaceAll(RegExp(r'[^0-9+*#]'), '');

    if (!mounted) return;

    if (cleaned.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Clipboard-e kono number nei'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    _nameFocus.unfocus();
    _phoneNotifier.value = cleaned;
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
                    hintStyle:
                        const TextStyle(fontSize: 12, color: Colors.white38),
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

              // নাম্বার দেখানোর বক্স + ছোট্ট Paste বাটন
              GestureDetector(
                onTap: () => _nameFocus.unfocus(),
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.only(left: 10, right: 6),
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
                      const Icon(Icons.phone, size: 15, color: Colors.white70),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ValueListenableBuilder<String>(
                          valueListenable: _phoneNotifier,
                          builder: (context, number, child) {
                            return Text(
                              number.isEmpty ? 'Tap digits' : number,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: number.isEmpty
                                    ? Colors.white38
                                    : Colors.white,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: _pasteFromClipboard,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2B2B2B),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.content_paste,
                                size: 12,
                                color: Colors.lightBlueAccent,
                              ),
                              SizedBox(width: 3),
                              Text(
                                'Paste',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.lightBlueAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 4),

              // কীবোর্ড বন্ধ থাকলে 0ms ভিজ্যুয়াল-রিঅ্যাকশন কী-প্যাড
              if (!keyboardOpen)
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            _FastPressKey(
                              onPress: () => _appendDigit('1'),
                              child: const _KeyText('1'),
                            ),
                            _FastPressKey(
                              onPress: () => _appendDigit('2'),
                              child: const _KeyText('2'),
                            ),
                            _FastPressKey(
                              onPress: () => _appendDigit('3'),
                              child: const _KeyText('3'),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            _FastPressKey(
                              onPress: () => _appendDigit('4'),
                              child: const _KeyText('4'),
                            ),
                            _FastPressKey(
                              onPress: () => _appendDigit('5'),
                              child: const _KeyText('5'),
                            ),
                            _FastPressKey(
                              onPress: () => _appendDigit('6'),
                              child: const _KeyText('6'),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            _FastPressKey(
                              onPress: () => _appendDigit('7'),
                              child: const _KeyText('7'),
                            ),
                            _FastPressKey(
                              onPress: () => _appendDigit('8'),
                              child: const _KeyText('8'),
                            ),
                            _FastPressKey(
                              onPress: () => _appendDigit('9'),
                              child: const _KeyText('9'),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            _FastPressKey(
                              onPress: () => _appendDigit('+'),
                              child: const _KeyText('+'),
                            ),
                            _FastPressKey(
                              onPress: () => _appendDigit('0'),
                              child: const _KeyText('0'),
                            ),
                            _FastPressKey(
                              onPress: _backspace,
                              onLongPress: _clearNumber,
                              child: const Icon(
                                Icons.backspace_outlined,
                                size: 18,
                                color: Colors.white70,
                              ),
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

class _KeyText extends StatelessWidget {
  final String text;
  const _KeyText(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }
}

/// 0ms ইনস্ট্যান্ট বাটন যা চাপ দেওয়ার সাথে সাথেই সবুজ হয়ে রিঅ্যাকশন দেখাবে
class _FastPressKey extends StatefulWidget {
  final Widget child;
  final VoidCallback onPress;
  final VoidCallback? onLongPress;

  const _FastPressKey({
    required this.child,
    required this.onPress,
    this.onLongPress,
  });

  @override
  State<_FastPressKey> createState() => _FastPressKeyState();
}

class _FastPressKeyState extends State<_FastPressKey> {
  bool _pressed = false;
  DateTime? _downTime;

  void _handleDown() {
    _downTime = DateTime.now();
    if (!_pressed) {
      setState(() => _pressed = true);
    }
    widget.onPress();
  }

  void _handleUp() {
    final down = _downTime;
    if (down == null) {
      if (mounted && _pressed) setState(() => _pressed = false);
      return;
    }
    final elapsed = DateTime.now().difference(down).inMilliseconds;
    final remaining = 95 - elapsed;
    if (remaining > 0) {
      Future.delayed(Duration(milliseconds: remaining), () {
        if (mounted) {
          setState(() => _pressed = false);
        }
      });
    } else {
      if (mounted && _pressed) {
        setState(() => _pressed = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => _handleDown(),
          onPointerUp: (_) => _handleUp(),
          onPointerCancel: (_) => _handleUp(),
          child: GestureDetector(
            onLongPress: widget.onLongPress,
            child: Transform.scale(
              scale: _pressed ? 0.93 : 1.0,
              child: Container(
                decoration: BoxDecoration(
                  color: _pressed
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFF1F1F1F),
                  borderRadius: BorderRadius.circular(8),
                  border: _pressed
                      ? Border.all(color: Colors.greenAccent, width: 1.2)
                      : null,
                ),
                alignment: Alignment.center,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
