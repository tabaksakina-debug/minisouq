import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/format.dart';
import '../../core/app_localizations.dart';
import '../auth/auth_cubit.dart';
import 'review.dart';
import 'review_repository.dart';
import 'reviews_cubit.dart';

/// Bloc "Avis" affiché en bas de la fiche produit.
class ReviewsSection extends StatelessWidget {
  const ReviewsSection({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthCubit>().state.user;
    if (user == null) return const SizedBox.shrink();

    return BlocProvider(
      create: (_) => ReviewsCubit(
        ReviewRepository(),
        productId: productId,
        userId: user.uid,
        userName: user.name,
        isAdmin: user.isAdmin,
      )..start(),
      child: _ReviewsView(uid: user.uid, isAdmin: user.isAdmin),
    );
  }
}

class _ReviewsView extends StatelessWidget {
  const _ReviewsView({required this.uid, required this.isAdmin});
  final String uid;
  final bool isAdmin;

  Future<void> _openSheet(BuildContext context, Review? mine) async {
    final cubit = context.read<ReviewsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ReviewSheet(cubit: cubit, existing: mine),
    );
    if (!context.mounted) return;
    if (done == true) {
      messenger.showSnackBar(SnackBar(content: Text(tr(context, 'Merci pour votre avis !'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<ReviewsCubit, ReviewsState>(
      builder: (context, state) {
        final mine = state.mine(uid);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(tr(context, 'Avis clients'), style: theme.textTheme.titleMedium),
                const Spacer(),
                const Icon(Icons.star, size: 20, color: Colors.amber),
                const SizedBox(width: 4),
                Text(
                  state.count == 0
                      ? tr(context, 'Pas encore d’avis')
                      : '${state.average.toStringAsFixed(1)} (${state.count})',
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (!isAdmin)
              state.canReview
                  ? OutlinedButton.icon(
                      onPressed: () => _openSheet(context, mine),
                      icon: const Icon(Icons.rate_review_outlined),
                      label: Text(
                        tr(context, mine == null ? 'Donner mon avis' : 'Modifier mon avis'),
                      ),
                    )
                  : Text(
                      tr(context, 'Vous pourrez donner votre avis une fois ce produit livré.'),
                      style: theme.textTheme.bodySmall,
                    ),
            const SizedBox(height: 8),
            if (!state.loaded)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else
              for (final r in state.reviews) _ReviewTile(review: r),
          ],
        );
      },
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars(this.rating);
  final int rating;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              i <= rating ? Icons.star : Icons.star_border,
              size: 16,
              color: Colors.amber,
            ),
        ],
      );
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});
  final Review review;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.userName,
                  style: theme.textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (review.createdAt != null)
                Text(
                  formatDate(review.createdAt!).split(' ').first,
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
          _Stars(review.rating),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(review.comment),
          ],
          const Divider(height: 16),
        ],
      ),
    );
  }
}

class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({required this.cubit, this.existing});
  final ReviewsCubit cubit;
  final Review? existing;

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  late int _rating = widget.existing?.rating ?? 0;
  late final _comment = TextEditingController(text: widget.existing?.comment);
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_rating == 0) {
      setState(() => _error = tr(context, 'Choisissez une note.'));
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await widget.cubit.submit(_rating, _comment.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _sending = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr(context, 'Votre avis'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => setState(() => _rating = i),
                  icon: Icon(
                    i <= _rating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 32,
                  ),
                ),
            ],
          ),
          TextField(
            controller: _comment,
            maxLength: 500,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: tr(context, 'Commentaire (facultatif)'),
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _sending ? null : _send,
              child: _sending
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(tr(context, 'Envoyer')),
            ),
          ),
        ],
      ),
    );
  }
}
