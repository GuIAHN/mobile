import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/photos/request_photo_gallery.dart';
import '../../domain/entities/chat_thread.dart';

class QuotedRequestComparison extends StatelessWidget {
  const QuotedRequestComparison({super.key, required this.request});
  final ChatThread request;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            'Cuando cotizaste${request.quotedRequestVersion == null ? '' : ' · versión ${request.quotedRequestVersion}'}',
            style: AppTypography.title),
        const SizedBox(height: 8),
        if (request.quotedRequest == null)
          Text('No hay una copia de la solicitud anterior disponible.',
              style: AppTypography.bodySm)
        else ...[
          Text(
              request.quotedRequest!.details?.trim().isNotEmpty == true
                  ? request.quotedRequest!.details!
                  : 'Sin descripción',
              style: AppTypography.body),
          const SizedBox(height: 12),
          RequestPhotoGallery(
              urls: request.quotedRequest!.photoUrls,
              title: 'FOTOS AL COTIZAR'),
        ],
        const SizedBox(height: 20),
        Text('Solicitud actual · versión ${request.contentVersion}',
            style: AppTypography.title),
        const SizedBox(height: 8),
        Text(
            request.details?.trim().isNotEmpty == true
                ? request.details!
                : 'Sin descripción',
            style: AppTypography.body),
        const SizedBox(height: 12),
        RequestPhotoGallery(
            urls: request.photoUrls.isNotEmpty
                ? request.photoUrls
                : [if (request.coverPhotoUrl != null) request.coverPhotoUrl!],
            title: 'FOTOS ACTUALES'),
      ]);
}
