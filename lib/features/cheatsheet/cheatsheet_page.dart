import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';

/// Real estate exam cheat sheet: standard terms, law and formulas
/// only (no official exam content).
class CheatSheetPage extends StatelessWidget {
  const CheatSheetPage({super.key});

  static const _sections = <String, List<(String, String)>>{
    'csAssess': [
      ('Fee simple', 'most complete ownership; sellable, inheritable'),
      ('Life estate', 'ends when the measuring life ends'),
      ('Leasehold', 'possession for a term, no ownership'),
      ('Easement', 'use of another\'s land for a purpose'),
      ('Dominant / servient', 'benefited land / burdened land'),
      ('Joint tenancy', 'right of survivorship to co-owners'),
      ('Tenancy in common', 'each share passes to own heirs'),
      ('Fixture', 'attached item that transfers with the land'),
    ],
    'csAirway': [
      ('Contract', 'agreement + sufficient consideration'),
      ('Consideration', 'value exchanged as inducement'),
      ('Statute of frauds', 'real estate contracts in writing'),
      ('Earnest money', 'buyer\'s good-faith deposit'),
      ('Specific performance', 'court orders exact performance'),
      ('Voidable', 'stands until the injured party voids it'),
      ('Option', 'paid right to buy at a fixed price in a period'),
      ('Fiduciary', 'acts in trust for the client\'s benefit'),
    ],
    'csTrauma': [
      ('7 protected classes', 'race, color, national origin, religion, sex, familial status, disability'),
      ('Familial status', 'families with children under 18'),
      ('Senior exception', 'qualified 55+ housing only'),
      ('Steering', 'guiding by protected class: illegal'),
      ('Lead paint disclosure', 'most pre-1978 housing, before signing'),
      ('Eminent domain', 'government taking for public use'),
      ('Zoning', 'local division of land into use zones'),
    ],
    'csMedical': [
      ('LTV', 'loan amount / appraised value'),
      ('Equity', 'current value - mortgage balance'),
      ('Escrow', 'lender account for taxes and insurance'),
      ('Fixed rate', 'same rate for the whole term'),
      ('5/1 ARM', 'fixed 5 years, then adjusts yearly'),
      ('APR', 'rate + points + fees; broader cost'),
      ('Amortization', 'payments shrink the balance over time'),
      ('1 discount point', '1% of the loan amount, at closing'),
    ],
    'csOps': [
      ('Commission', 'sale price x commission rate'),
      ('Seller net', 'price x (1 - commission rate)'),
      ('DTI', 'monthly debts / gross monthly income'),
      ('Rectangle area', 'length x width'),
      ('1 acre', '43,560 sq ft'),
      ('Proration', 'annual / 365 x days'),
      ('Monthly interest', 'balance x annual rate / 12'),
      ('Appreciation %', 'gain / original value'),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('cheatSheetTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(context.tr('cheatSheetSub'), style: t.bodyMedium),
          const SizedBox(height: 16),
          for (final s in _sections.entries) ...[
            Text(context.tr(s.key), style: t.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Table(
                  columnWidths: const {0: FlexColumnWidth(2), 1: FlexColumnWidth(3)},
                  children: [
                    for (final row in s.value)
                      TableRow(children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(row.$1,
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(row.$2),
                        ),
                      ]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(context.tr('cheatSheetNote'), style: t.bodySmall),
        ],
      ),
    );
  }
}
