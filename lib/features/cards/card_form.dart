import 'package:material_ui/material_ui.dart';

class CardForm extends StatefulWidget {
  const CardForm({
    super.key,
    this.initialFront = '',
    this.initialBack = '',
    this.initialTags = '',
    this.isEditing = false,
    required this.onSave,
    this.onLookUp,
  });

  final String initialFront;
  final String initialBack;
  final String initialTags;
  final bool isEditing;
  final Future<void> Function(String front, String back, String tags) onSave;

  /// Returns a definition for a word. No button is shown when this is null.
  final Future<String> Function(String word)? onLookUp;

  @override
  State<CardForm> createState() => _CardFormState();
}

class _CardFormState extends State<CardForm> {
  final _formKey = GlobalKey<FormState>();
  late final _front = TextEditingController(text: widget.initialFront);
  late final _back = TextEditingController(text: widget.initialBack);
  late final _tags = TextEditingController(text: widget.initialTags);
  bool _saving = false;
  bool _lookingUp = false;

  @override
  void dispose() {
    _front.dispose();
    _back.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSave(_front.text, _back.text, _tags.text);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not save the card. Please try again.')),
      );
    }
  }

  Future<void> _lookUp() async {
    final word = _front.text.trim();
    if (word.isEmpty) {
      _showMessage('Type a word on the front first.');
      return;
    }

    setState(() => _lookingUp = true);
    try {
      final definition = await widget.onLookUp!(word);
      if (!mounted) return;

      final use = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(word),
          content: SingleChildScrollView(child: Text(definition)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Use as answer')),
          ],
        ),
      );
      if (use == true && mounted) {
        // The back field holds at most 500 characters.
        _back.text = definition.characters.take(500).toString();
      }
    } catch (e) {
      if (mounted) _showMessage('$e');
    } finally {
      if (mounted) setState(() => _lookingUp = false);
    }
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _front,
              maxLength: 200,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  labelText: 'Front (question)',
                  border: OutlineInputBorder()),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter the front of the card'
                  : null,
            ),
            if (widget.onLookUp != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _lookingUp ? null : _lookUp,
                  icon: _lookingUp
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.menu_book),
                  label: const Text('Look up'),
                ),
              ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _back,
              maxLength: 500,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  labelText: 'Back (answer)', border: OutlineInputBorder()),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter the back of the card'
                  : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _tags,
              maxLength: 100,
              decoration: const InputDecoration(
                  labelText: 'Tags (optional)',
                  hintText: 'biology, chapter 3',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _submit,
                child: Text(widget.isEditing ? 'Save changes' : 'Add card'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
