/// Epley estimates get unreliable above ~12 reps, so the heavy-set input stops there.
const maxHeavySetReps = 12;

/// Estimated one-rep max from a heavy set. One rep *is* the 1RM, so it is
/// returned as-is (plain Epley would add 3%).
double estimateOneRepMax(double weightKg, int reps) {
  if (reps <= 1) return weightKg;
  return weightKg * (1 + reps / 30);
}
