import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/current_user.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/dash_async.dart';

/// What an upload is told about the plate (#3576), asked between the pick and the
/// upload: true or false, or null when the user backed out and nothing should go.
///
/// Where the server does not serve the flag the question is not asked at all
/// (false), since an older server would take the answer and keep nothing. Without
/// `printers:clear_plate` the switch is shown off and cannot be moved: the upload
/// is still offered, as in the web.
Future<bool?> askUploadClearsPlate(
  BuildContext context,
  WidgetRef ref,
  String filename,
) async {
  if (!ref.read(libraryClearsPlateProvider).orFalse) return false;
  // Who this is, settled before the switch is drawn: an identity still on its
  // way reads as "may", and a switch that then goes dead is one tapped wrong.
  await ref.read(currentUserProvider.future).catchError((Object _) => null);
  if (!context.mounted) return null;
  final may = ref.read(permissionProvider(Permissions.printersClearPlate));
  return showDialog<bool>(
    context: context,
    builder: (_) => _UploadDialog(filename: filename, may: may),
  );
}

class _UploadDialog extends StatefulWidget {
  const _UploadDialog({required this.filename, required this.may});

  final String filename;
  final bool may;

  @override
  State<_UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<_UploadDialog> {
  bool _clears = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return logSurface(
      'files.upload_options',
      AlertDialog(
        scrollable: true,
        title: Text(widget.filename),
        content: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.queueOptClearsPlate),
          value: _clears,
          onChanged: widget.may ? (v) => setState(() => _clears = v) : null,
        ).tagged('files.upload_options.clears_plate'),
        actions: [
          logTag(
            'files.upload_options.cancel',
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
          ),
          logTag(
            'files.upload_options.upload',
            FilledButton(
              onPressed: () => Navigator.pop(context, _clears),
              child: Text(l10n.fmUpload),
            ),
          ),
        ],
      ),
    );
  }
}
