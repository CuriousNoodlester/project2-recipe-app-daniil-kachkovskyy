import '../models/recipe.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/weekly_plan.dart';

class PlannerService {
  final DocumentReference<Map<String, dynamic>> user;
  PlannerService(String uid)
    : user = FirebaseFirestore.instance.collection('users').doc(uid);

  Stream<Plan> watchWeek(DateTime start) => user
      .collection('mealPlans')
      .where(FieldPath.documentId, isGreaterThanOrEqualTo: dayId(start))
      .where(FieldPath.documentId, isLessThan: dayId(shiftDay(start, 7)))
      .orderBy(FieldPath.documentId)
      .limit(7)
      .snapshots()
      .map(
        (snap) => {
          for (final doc in snap.docs)
            doc.id: {
              for (final slot in slots.keys)
                if (doc.data()[slot] is String)
                  slot: doc.data()[slot] as String,
            },
        },
      );

  Future<void> clearWeek(DateTime start) async {
    final batch = user.firestore.batch();
    for (var i = 0; i < 7; i++) {
      batch.delete(user.collection('mealPlans').doc(dayId(shiftDay(start, i))));
    }
    batch.delete(list(start));
    await batch.commit();
  }

  Future<void> change(
    String day,
    String slot,
    String? previous,
    String? next,
  ) async {
    final ref = user.collection('mealPlans').doc(day);
    await user.firestore.runTransaction((transaction) async {
      final current = (await transaction.get(ref)).data()?[slot];
      if (current != previous) {
        throw StateError('A refeição já foi alterada. Volta a escolher.');
      }
      if (next != null) {
        final recipe = await transaction.get(
          user.collection('recipes').doc(next),
        );
        if (!recipe.exists) throw StateError('A receita já não existe.');
        if (!fitsMeal(slot, recipe.data()?['category'] ?? '')) {
          throw StateError('A categoria mudou. Escolhe outra receita.');
        }
      }
      transaction.set(ref, {
        slot: next ?? FieldValue.delete(),
      }, SetOptions(merge: true));
    });
  }

  DocumentReference<Map<String, dynamic>> list(DateTime week) =>
      user.collection('shoppingLists').doc(dayId(week));
  Stream<Set<String>> checked(DateTime week) => list(week).snapshots().map(
    (s) => ((s.data()?['checked'] as List?) ?? []).whereType<String>().toSet(),
  );
  Future<void> check(DateTime week, List<String> keys, bool value) =>
      list(week).set({
        'checked': value
            ? FieldValue.arrayUnion(keys)
            : FieldValue.arrayRemove(keys),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
}
