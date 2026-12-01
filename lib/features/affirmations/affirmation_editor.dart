import 'package:flutter/material.dart';
import '../../data/models/affirmation.dart';

class AffirmationEditor extends StatefulWidget {
  const AffirmationEditor({super.key, this.affirmation});
  final Affirmation? affirmation;

  @override
  State<AffirmationEditor> createState() => _AffirmationEditorState();
}

class _AffirmationEditorState extends State<AffirmationEditor> {
  late final TextEditingController _textController;
  late String _category;
  final _formKey = GlobalKey<FormState>();
  static const categories = [
    'Personal',
    'Growth',
    'Confidence',
    'Wellbeing',
    'Career',
    'Relationships',
    'Health'
  ];

  @override
  void initState() {
    super.initState();
    _textController =
        TextEditingController(text: widget.affirmation?.text ?? '');
    _category = widget.affirmation?.category ?? 'Personal';
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              22, 12, 22, 22 + MediaQuery.viewInsetsOf(context).bottom),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                    widget.affirmation == null
                        ? 'A thought to keep close'
                        : 'Edit affirmation',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface)),
                const SizedBox(height: 7),
                Text(
                  'Write something you want to remind yourself of.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _textController,
                  autofocus: true,
                  maxLines: 4,
                  maxLength: 180,
                  decoration: const InputDecoration(
                      hintText: 'I am becoming…', alignLabelWithHint: true),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Add your affirmation first.'
                      : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: categories
                      .map((category) => DropdownMenuItem(
                          value: category, child: Text(category)))
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _category = value ?? 'Personal'),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        Navigator.pop(
                            context, (_textController.text.trim(), _category));
                      }
                    },
                    child: Text(widget.affirmation == null
                        ? 'Save affirmation'
                        : 'Save changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
