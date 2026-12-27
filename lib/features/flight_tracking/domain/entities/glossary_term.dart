/// One Aviation Glossary entry (static educational content).
class GlossaryTerm {
  const GlossaryTerm({
    required this.term,
    required this.definition,
    this.abbreviation,
    this.arabicTerm,
  });

  /// Display term, e.g. `Squawk`.
  final String term;

  /// Optional short abbreviation, e.g. `SSR`.
  final String? abbreviation;

  /// Plain-language English definition.
  final String definition;

  /// Arabic rendering of the term, when known.
  final String? arabicTerm;
}

/// Case-insensitive filter across term, abbreviation, definition, Arabic.
List<GlossaryTerm> filterGlossary(List<GlossaryTerm> terms, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return terms;
  return terms.where((t) {
    return t.term.toLowerCase().contains(q) ||
        (t.abbreviation?.toLowerCase().contains(q) ?? false) ||
        t.definition.toLowerCase().contains(q) ||
        (t.arabicTerm?.contains(q) ?? false);
  }).toList();
}
