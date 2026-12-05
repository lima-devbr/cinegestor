import 'package:flutter/material.dart';

/// Seletor rápido de peças e insumos utilizados na resolução de uma OS.
class PartsUsedSelector extends StatefulWidget {
  final List<String> initialParts;
  final ValueChanged<List<String>> onChanged;

  const PartsUsedSelector({
    super.key,
    this.initialParts = const [],
    required this.onChanged,
  });

  static const List<String> commonParts = [
    'Capa de Assento',
    'Capa de Encosto',
    'Mola de Assento',
    'Arremate',
    'Parafuso / Porca',
    'Braço de Poltrona',
    'Lâmpada / LED',
    'Placa / Identificador',
  ];

  @override
  State<PartsUsedSelector> createState() => _PartsUsedSelectorState();
}

class _PartsUsedSelectorState extends State<PartsUsedSelector> {
  final Map<String, int> _selectedQuantities = {};
  final TextEditingController _customController = TextEditingController();

  @override
  void initState() {
    super.initState();
    for (final item in widget.initialParts) {
      final match = RegExp(r'^(\d+)x\s+(.+)$').firstMatch(item.trim());
      if (match != null) {
        final qty = int.tryParse(match.group(1)!) ?? 1;
        final name = match.group(2)!.trim();
        _selectedQuantities[name] = qty;
      } else if (item.trim().isNotEmpty) {
        _selectedQuantities[item.trim()] = 1;
      }
    }
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _emitChange() {
    final formatted = _selectedQuantities.entries
        .where((e) => e.value > 0)
        .map((e) => '${e.value}x ${e.key}')
        .toList();
    widget.onChanged(formatted);
  }

  void _increment(String part) {
    setState(() {
      _selectedQuantities[part] = (_selectedQuantities[part] ?? 0) + 1;
    });
    _emitChange();
  }

  void _decrement(String part) {
    final current = _selectedQuantities[part] ?? 0;
    if (current <= 0) return;
    setState(() {
      if (current == 1) {
        _selectedQuantities.remove(part);
      } else {
        _selectedQuantities[part] = current - 1;
      }
    });
    _emitChange();
  }

  void _addCustomPart() {
    final text = _customController.text.trim();
    if (text.isEmpty) return;
    _increment(text);
    _customController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final allKeys = <String>{
      ...PartsUsedSelector.commonParts,
      ..._selectedQuantities.keys,
    }.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Peças / Insumos Utilizados (opcional)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: allKeys.map((part) {
            final qty = _selectedQuantities[part] ?? 0;
            final isSelected = qty > 0;
            return Container(
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF0F766E).withValues(alpha: 0.12)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF0F766E)
                      : const Color(0xFFCBD5E1),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => isSelected ? _decrement(part) : _increment(part),
                    child: Text(
                      isSelected ? '${qty}x $part' : part,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected
                            ? const Color(0xFF0F766E)
                            : const Color(0xFF475569),
                      ),
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _increment(part),
                      child: const Icon(
                        Icons.add_circle_outline,
                        size: 16,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _customController,
                decoration: InputDecoration(
                  hintText: 'Outro insumo (ex: Pistão, Cabo)...',
                  hintStyle: const TextStyle(fontSize: 12),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                style: const TextStyle(fontSize: 13),
                onSubmitted: (_) => _addCustomPart(),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              onPressed: _addCustomPart,
              icon: const Icon(Icons.add_box_rounded, color: Color(0xFF0F766E)),
              tooltip: 'Adicionar insumo',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ],
    );
  }
}
