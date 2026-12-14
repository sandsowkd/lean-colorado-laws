import Std

namespace ColoradoLaw.Periods

/-- C.R.S. 2-4-108(1) counts forward from the day after the trigger.
    Consecutive civil dates are represented by ordinals, not elapsed seconds. -/
def nominal (event days : Nat) := event + days
theorem first_excluded_last_included (event days : Nat) :
    (List.range' (event + 1) days).length = days ∧
    ∀ day, day ∈ List.range' (event + 1) days ↔ event < day ∧ day ≤ nominal event days := by
  simp [nominal]
  intro day
  omega

/-- Under (2), search for the first non-weekend, nonholiday date. A finite
    calendar with no known open date returns none rather than guessing. -/
def nextOpen (closed : Nat → Bool) (day : Nat) : Nat → Option Nat
  | 0 => none
  | n+1 => if closed day then nextOpen closed (day+1) n else some day

def FirstOpen (closed : Nat → Bool) (start result : Nat) : Prop :=
  start ≤ result ∧ closed result = false ∧ ∀ t, start ≤ t → t < result → closed t = true

theorem nextOpen_iff (closed : Nat → Bool) (start result fuel : Nat) :
    nextOpen closed start fuel = some result ↔
    FirstOpen closed start result ∧ result < start + fuel := by
  induction fuel generalizing start with
  | zero =>
    simp only [nextOpen, FirstOpen]
    constructor
    · intro h; contradiction
    · rintro ⟨⟨h,_,_⟩,lt⟩; omega
  | succ n ih =>
    rw [nextOpen]
    cases h : closed start with
    | true =>
      simp only [if_true, ih, FirstOpen]
      constructor
      · rintro ⟨⟨le,ok,prev⟩,lt⟩
        refine ⟨⟨by omega,ok,?_⟩,by omega⟩
        intro t a b
        by_cases e : t = start
        · rw [e]; exact h
        exact prev t (by omega) b
      · rintro ⟨⟨le,ok,prev⟩,lt⟩
        have ne : start ≠ result := by intro e; rw [e,ok] at h; contradiction
        exact ⟨⟨by omega,ok,fun t a b => prev t (by omega) b⟩,by omega⟩
    | false =>
      simp only [Bool.false_eq_true, if_false, Option.some.injEq, FirstOpen]
      constructor
      · intro e
        subst result
        exact ⟨⟨(Nat.le_refl _),h,by intros; omega⟩,by omega⟩
      · rintro ⟨⟨le,_,prev⟩,_⟩
        apply Decidable.byContradiction
        intro ne
        have bad := prev start (Nat.le_refl _) (by omega)
        simp [h] at bad

theorem unique (closed : Nat → Bool) (s a b : Nat)
    (ha : FirstOpen closed s a) (hb : FirstOpen closed s b) : a = b := by
  rcases ha with ⟨ea,oa,pa⟩
  rcases hb with ⟨eb,ob,pb⟩
  rcases Nat.lt_trichotomy a b with lt|eq|gt
  · have h := pb a ea lt; simp [oa] at h
  · exact eq
  · have h := pa b eb gt; simp [ob] at h

/-- Subsection (3), given the length of the concluding month. -/
def monthEnd (original finalMonthLength : Nat) := min original finalMonthLength

theorem month_rule (original finalMonthLength : Nat) :
    monthEnd original finalMonthLength =
      if original ≤ finalMonthLength then original else finalMonthLength := by
  unfold monthEnd
  split
  · exact Nat.min_eq_left (by assumption)
  · exact Nat.min_eq_right (by omega)

def weekend (weekday : Nat) : Bool := decide (weekday % 7 ≥ 5)

/-- Start with Monday = 0. Returns an offset, before any special holidays. -/
def offset (weekday duration : Nat) : Option Nat :=
  nextOpen (fun d => weekend (weekday + d)) duration 3

theorem weekend_only_bound (weekday duration : Nat) :
    ∃ d, offset weekday duration = some d ∧ duration ≤ d ∧ d ≤ duration + 2 := by
  unfold offset
  simp only [nextOpen,weekend,decide_eq_true_eq]
  split <;> try split <;> try split
  all_goals first | exact ⟨_,rfl,by omega,by omega⟩ | omega

/-- Simultaneous upper limits that share a trigger and cover the same duty
    are satisfied by the earlier deadline. A difference by itself is insufficient. -/
theorem joint_upper_bound (t a b : Nat) :
    (t ≤ a ∧ t ≤ b) ↔ t ≤ min a b := by omega

theorem opposite_bounds (earliest latest : Nat) :
    (¬ ∃ day, earliest ≤ day ∧ day ≤ latest) ↔ latest < earliest := by
  constructor
  · intro h
    have notLe : ¬ earliest ≤ latest := fun le => h ⟨earliest,Nat.le_refl _,le⟩
    omega
  · rintro lt ⟨day,ha,hb⟩
    omega

structure Extract where
  citation : String
  days : Nat
  locator : String
  deriving Repr

def decode (s : String) : Option Extract := do
  let [citation, duration, locator] := s.splitOn "\t" | none
  let days ← duration.toNat?
  if days == 0 || citation.isEmpty || locator.isEmpty then none
  else some ⟨citation, days, locator⟩

example : nextOpen (fun t => weekend t || t == 7) 5 4 = some 8 := by decide
example : nextOpen (fun _ => true) 100 200 = none := by decide
example : monthEnd 31 28 = 28 := by decide
example : monthEnd 31 29 = 29 := by decide

end ColoradoLaw.Periods
