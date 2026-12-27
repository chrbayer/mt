import 'package:material_ui/material_ui.dart';

import '../../../domain/lesson.dart';
import '../../../domain/money.dart';
import '../../../domain/task.dart';
import '../../../l10n/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../l10n/task_texts.dart';
import '../../../theme/app_theme.dart';
import 'money_piece.dart';

const _text = TextStyle(
  fontSize: 46,
  fontWeight: FontWeight.w600,
  color: AppColors.text,
  fontFeatures: [FontFeature.tabularFigures()],
);

Widget _card({required String title, required Widget child}) => Container(
      padding: const EdgeInsets.fromLTRB(28, 14, 28, 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider, width: 3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: _text.copyWith(fontSize: 34, color: AppColors.textMuted)),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );

/// The price list of a shopping task and what is on the shopping list.
class ShoppingCards extends StatelessWidget {
  final Task task;

  const ShoppingCards({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final whole = task.form == TaskForm.shopping;
    Widget cell(String text, {bool end = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Text(
            text,
            textAlign: end ? TextAlign.end : TextAlign.start,
            style: _text,
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _card(
          title: l10n.shopPriceList,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            children: [
              for (final item in priceListFor(task.a, task.b))
                TableRow(children: [
                  cell('${item.emoji}  '),
                  cell('${shopItemName(l10n, item)}     '),
                  cell(
                    formatShortMoney(
                        l10n, whole ? item.wholeCents : item.oddCents),
                    end: true,
                  ),
                ]),
            ],
          ),
        ),
        const SizedBox(width: 32),
        _card(
          title: l10n.shopShoppingList,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final line in task.purchases)
                cell('${line.quantity} × ${line.item.emoji}'),
            ],
          ),
        ),
      ],
    );
  }
}

/// The till: the price on a tag and what is handed over, drawn.
class TillPicture extends StatelessWidget {
  final int price;
  final int paid;

  const TillPicture({super.key, required this.price, required this.paid});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 30, 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.textMuted, width: 3),
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(56),
              right: Radius.circular(12),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The hole the string goes through.
              const Icon(Icons.circle_outlined,
                  size: 24, color: AppColors.textMuted),
              const SizedBox(width: 18),
              Text(formatMoney(l10n, price),
                  style: _text.copyWith(fontSize: 58)),
            ],
          ),
        ),
        const SizedBox(width: 26),
        const Icon(Icons.arrow_back, size: 56, color: AppColors.textMuted),
        const SizedBox(width: 26),
        // An amount stored in the other currency may have no piece here.
        if (currencyOf(l10n).hasPiece(paid))
          MoneyPiece(cents: paid, unit: 5)
        else
          Text(formatMoney(l10n, paid), style: _text.copyWith(fontSize: 58)),
      ],
    );
  }
}
