import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

class WhyLink extends StatelessWidget {
  const WhyLink(this.insightId, {super.key});

  final String insightId;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => context.push('/why/$insightId'),
      child: Text(AppLocalizations.of(context).whyDoISayIt),
    );
  }
}
