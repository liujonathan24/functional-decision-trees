namespace KFold

def rangeFrom (a : Nat) (m : Nat) : List Nat :=
  match m with
  | 0 => []
  | m + 1 => a :: rangeFrom (a + 1) m

def range (a b : Nat) : List Nat := rangeFrom a (b - a)

def splitPart (k i index : Nat) (order : List Nat) : List Nat × List Nat :=
  match order with
  | [] => ([], [])
  | p :: rest =>
    if index % k = i then
      (p :: (splitPart k i (index + 1) rest).1, (splitPart k i (index + 1) rest).2)
    else
      ((splitPart k i (index + 1) rest).1, p :: (splitPart k i (index + 1) rest).2)

def testSet (k i n : Nat) : List Nat := (splitPart k i 0 (range 0 n)).1

def trainSet (k i n : Nat) : List Nat := (splitPart k i 0 (range 0 n)).2

theorem rangeFrom_zero (a : Nat) : rangeFrom a 0 = [] := by
  rfl

theorem rangeFrom_succ (a m : Nat) : rangeFrom a (m + 1) = a :: rangeFrom (a + 1) m := by
  rfl

theorem range_zero (n : Nat) : range 0 n = rangeFrom 0 n := by
  simp [range]

theorem test_nil (k i index : Nat) : (splitPart k i index []).1 = [] := by
  rfl

theorem train_nil (k i index : Nat) : (splitPart k i index []).2 = [] := by
  rfl

theorem mem_test_cons (k i index p j : Nat) (rest : List Nat) :
    j ∈ (splitPart k i index (p :: rest)).1 ↔
      (j = p ∧ index % k = i) ∨ j ∈ (splitPart k i (index + 1) rest).1 := by
  by_cases h : index % k = i
  · simp [splitPart, h]
  · simp [splitPart, h]

theorem mem_train_cons (k i index p j : Nat) (rest : List Nat) :
    j ∈ (splitPart k i index (p :: rest)).2 ↔
      (j = p ∧ ¬ index % k = i) ∨ j ∈ (splitPart k i (index + 1) rest).2 := by
  by_cases h : index % k = i
  · simp [splitPart, h]
  · simp [splitPart, h]

theorem first_or_rest (a m j : Nat) (P : Nat → Prop) :
    (a ≤ j ∧ j < a + (m + 1) ∧ P j) ↔
      (j = a ∧ P a) ∨ (a + 1 ≤ j ∧ j < a + 1 + m ∧ P j) := by
  constructor
  · intro ⟨h1, h2, hp⟩
    by_cases hja : j = a
    · subst hja
      exact Or.inl ⟨rfl, hp⟩
    · exact Or.inr ⟨by omega, by omega, hp⟩
  · intro h
    cases h with
    | inl h =>
      obtain ⟨hja, hp⟩ := h
      subst hja
      exact ⟨Nat.le_refl _, by omega, hp⟩
    | inr h =>
      obtain ⟨h1, h2, hp⟩ := h
      exact ⟨by omega, by omega, hp⟩

theorem mem_test_iff (k i a m j : Nat) :
    j ∈ (splitPart k i a (rangeFrom a m)).1 ↔ a ≤ j ∧ j < a + m ∧ j % k = i := by
  induction m generalizing a with
  | zero =>
    rw [rangeFrom_zero, test_nil]
    constructor
    · intro h
      cases h
    · intro ⟨h1, h2, _⟩
      omega
  | succ m ih =>
    rw [rangeFrom_succ, mem_test_cons, ih (a + 1)]
    exact (first_or_rest a m j (fun x => x % k = i)).symm

theorem mem_train_iff (k i a m j : Nat) :
    j ∈ (splitPart k i a (rangeFrom a m)).2 ↔ a ≤ j ∧ j < a + m ∧ ¬ j % k = i := by
  induction m generalizing a with
  | zero =>
    rw [rangeFrom_zero, train_nil]
    constructor
    · intro h
      cases h
    · intro ⟨h1, h2, _⟩
      omega
  | succ m ih =>
    rw [rangeFrom_succ, mem_train_cons, ih (a + 1)]
    exact (first_or_rest a m j (fun x => ¬ x % k = i)).symm

theorem in_test (k i n j : Nat) : j ∈ testSet k i n ↔ j < n ∧ j % k = i := by
  unfold testSet
  rw [range_zero, mem_test_iff]
  constructor
  · intro ⟨_, h2, h3⟩
    exact ⟨by omega, h3⟩
  · intro ⟨h2, h3⟩
    exact ⟨Nat.zero_le j, by omega, h3⟩

theorem in_train (k i n j : Nat) : j ∈ trainSet k i n ↔ j < n ∧ ¬ j % k = i := by
  unfold trainSet
  rw [range_zero, mem_train_iff]
  constructor
  · intro ⟨_, h2, h3⟩
    exact ⟨by omega, h3⟩
  · intro ⟨h2, h3⟩
    exact ⟨Nat.zero_le j, by omega, h3⟩

theorem tested_exactly_once (k n j : Nat) (hk : 0 < k) (hj : j < n) :
    ∃ i, i < k ∧ j ∈ testSet k i n ∧ ∀ i', j ∈ testSet k i' n → i' = i := by
  refine ⟨j % k, Nat.mod_lt j hk, (in_test k (j % k) n j).2 ⟨hj, rfl⟩, ?_⟩
  intro i' h
  exact ((in_test k i' n j).1 h).2.symm

theorem no_leakage (k i n j : Nat) : ¬ (j ∈ testSet k i n ∧ j ∈ trainSet k i n) := by
  intro ⟨ht, hr⟩
  exact ((in_train k i n j).1 hr).2 ((in_test k i n j).1 ht).2

end KFold
