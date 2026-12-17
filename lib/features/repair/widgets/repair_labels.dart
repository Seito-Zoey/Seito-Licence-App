import 'package:flutter/widgets.dart';

import '../../../shared/l10n/l10n_x.dart';
import '../domain/entities/draft_photo.dart';
import '../domain/entities/special_fee.dart';

/// 相片类别 / 特别费用类别的文案映射（枚举 → typed getter，穷举 switch）。
String photoCategoryLabel(BuildContext context, PhotoCategory c) => switch (c) {
  PhotoCategory.machine => context.l10n.repairPhotoCatMachine,
  PhotoCategory.before => context.l10n.repairPhotoCatBefore,
  PhotoCategory.after => context.l10n.repairPhotoCatAfter,
  PhotoCategory.note => context.l10n.repairPhotoCatNote,
};

String feeCategoryLabel(BuildContext context, FeeCategory c) => switch (c) {
  FeeCategory.maClient => context.l10n.repairFeeCatMaClient,
  FeeCategory.maTime => context.l10n.repairFeeCatMaTime,
  FeeCategory.transport => context.l10n.repairFeeCatTransport,
  FeeCategory.loan => context.l10n.repairFeeCatLoan,
  FeeCategory.misc => context.l10n.repairFeeCatMisc,
};
