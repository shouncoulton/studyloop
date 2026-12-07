import 'package:material_ui/material_ui.dart';

import '../../domain/deck.dart';

class DeckFormSheet extends StatefulWidget {
  const DeckFormSheet({super.key, this.deck, required this.onSave});

  final Deck? deck;
  final Future<void> Function(String name, String description, int colorValue)
      onSave;

  @override
  State<DeckFormSheet> createState() => _DeckFormSheetState();
}

class _DeckFormSheetState extends State<DeckFormSheet> {
  static const _palette = [
    0xFF3F51B5,
    0xFF009688,
    0xFFFF9800,
    0xFFE91E63,
    0xFF4CAF50,
    0xFF9C27B0,
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.deck?.name ?? '');
  late final TextEditingController _description =
      TextEditingController(text: widget.deck?.description ?? '');
  late int _color = widget.deck?.colorValue ?? _palette.first;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSave(_name.text, _description.text, _color);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not save the deck. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.deck != null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(isEditing ? 'Edit deck' : 'New deck',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                maxLength: 60,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                    labelText: 'Name', border: OutlineInputBorder()),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a deck name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _description,
                maxLength: 200,
                maxLines: 2,
                decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    border: OutlineInputBorder()),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                children: [
                  for (final c in _palette)
                    GestureDetector(
                      onTap: () => setState(() => _color = c),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(c),
                        child: _color == c
                            ? const Icon(Icons.check,
                                size: 18, color: Colors.white)
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: Text(isEditing ? 'Save changes' : 'Create deck'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
