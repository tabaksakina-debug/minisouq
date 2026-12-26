import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../orders/order_repository.dart' show OrderException;
import 'review.dart';
import 'review_repository.dart';

class ReviewsState extends Equatable {
  const ReviewsState({
    this.reviews = const [],
    this.loaded = false,
    this.canReview = false,
  });

  final List<Review> reviews;
  final bool loaded;
  final bool canReview;

  int get count => reviews.length;
  double get average => reviews.isEmpty
      ? 0
      : reviews.fold<int>(0, (s, r) => s + r.rating) / reviews.length;

  Review? mine(String uid) {
    for (final r in reviews) {
      if (r.userId == uid) return r;
    }
    return null;
  }

  ReviewsState copyWith({
    List<Review>? reviews,
    bool? loaded,
    bool? canReview,
  }) =>
      ReviewsState(
        reviews: reviews ?? this.reviews,
        loaded: loaded ?? this.loaded,
        canReview: canReview ?? this.canReview,
      );

  @override
  List<Object?> get props => [reviews, loaded, canReview];
}

class ReviewsCubit extends Cubit<ReviewsState> {
  ReviewsCubit(
    this._repo, {
    required this.productId,
    required this.userId,
    required this.userName,
    required this.isAdmin,
  }) : super(const ReviewsState());

  final ReviewRepository _repo;
  final String productId;
  final String userId;
  final String userName;
  final bool isAdmin;
  StreamSubscription<List<Review>>? _sub;

  Future<void> start() async {
    _sub = _repo.watchReviews(productId).listen(
          (list) => emit(state.copyWith(reviews: list, loaded: true)),
          onError: (Object _) => emit(state.copyWith(loaded: true)),
        );
    if (isAdmin) return;
    try {
      final ok = await _repo.hasReceived(userId, productId);
      if (!isClosed) emit(state.copyWith(canReview: ok));
    } catch (_) {
      // Pas de droit d'avis si la vérification échoue.
    }
  }

  /// Retourne null si tout va bien, sinon un message d'erreur.
  Future<String?> submit(int rating, String comment) async {
    try {
      await _repo.submit(
        productId: productId,
        userId: userId,
        userName: userName,
        rating: rating,
        comment: comment.trim(),
      );
      return null;
    } on OrderException catch (e) {
      return e.message;
    } on FirebaseException catch (e) {
      return e.code == 'permission-denied'
          ? 'Action refusée.'
          : 'Erreur Firebase (${e.code}).';
    } catch (_) {
      return 'Une erreur est survenue. Réessayez.';
    }
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
