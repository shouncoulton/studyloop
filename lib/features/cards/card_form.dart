import 'package:material_ui/material_ui.dart';

class CardForm extends StatefulWidget {
  const CardForm({
    super.key,
    this.initialFront = '',
    this.initialBack = '',
    this.initialTags = '',
    this.isEditing = false,
    required this.onSave,
  });

  final String initialFront;
  final String initialBack;
  final String initialTags;
  final bool isEditing;
  final Future<void> Function(String front, String back, String tags) onSave;

  @override
  State<CardForm> createState() => _CardFormState();
}

class _CardFormState extends State<CardForm> {
  final _formKey = GlobalKey<FormState>();
  late final _front = TextEditingController(text: widget.initialFront);
  late final _back = TextEditingController(text: widget.initialBack);
  late final _tags = TextEditingController(text: widget.initialTags);
  bool _saving = false;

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
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save card: $e')),
      );
    }
  }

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
