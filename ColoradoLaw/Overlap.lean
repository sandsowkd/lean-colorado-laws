import ColoradoLaw.Model

namespace ColoradoLaw

def Scenario.Consistent (scenario : Scenario) : Prop :=
  ∀ fact, fact ∈ scenario.present → fact ∉ scenario.absent

theorem Scope.applies_iff (scope : Scope) (scenario : Scenario) :
    scope.check scenario = .applies ↔
      scenario.Consistent ∧
      (∀ fact, fact ∈ scope.required → fact ∈ scenario.present) ∧
      (∀ fact, fact ∈ scope.excluded → fact ∈ scenario.absent) := by
  classical
  simp only [Scope.check, Bool.or_eq_true, Bool.and_eq_true, List.any_eq_true,
    List.all_eq_true, List.contains_iff_mem]
  constructor
  · intro checked
    split at checked
    · contradiction
    · rename_i noConflict
      split at checked
      · contradiction
      · split at checked
        · rename_i applies
          exact ⟨fun fact present absent => noConflict ⟨fact, present, absent⟩, applies⟩
        · contradiction
  · rintro ⟨consistent, needed, exceptions⟩
    have noConflict : ¬ ∃ fact, fact ∈ scenario.present ∧ fact ∈ scenario.absent :=
      fun ⟨fact, present, absent⟩ => consistent fact present absent
    have noBlocked : ¬ ((∃ fact, fact ∈ scope.required ∧ fact ∈ scenario.absent) ∨
        (∃ fact, fact ∈ scope.excluded ∧ fact ∈ scenario.present)) := by
      rintro (⟨fact, member, absent⟩ | ⟨fact, member, present⟩)
      · exact consistent fact (needed fact member) absent
      · exact consistent fact present (exceptions fact member)
    simp only [noConflict, noBlocked, if_false, if_pos (And.intro needed exceptions)]

/-- For conjunctions of signed facts, the union of both scopes is a canonical
    candidate. Domain constraints such as dates or legally exclusive categories
    must be represented as scope facts by the model author. -/
def jointScenario (first second : Scope) : Scenario :=
  ⟨first.required ++ second.required, first.excluded ++ second.excluded⟩

def scopesOverlap (first second : Scope) : Bool :=
  let scenario := jointScenario first second
  first.check scenario == .applies && second.check scenario == .applies

theorem scopesOverlap_iff (first second : Scope) :
    scopesOverlap first second = true ↔
      ∃ scenario, first.check scenario = .applies ∧ second.check scenario = .applies := by
  constructor
  · intro check
    exact ⟨jointScenario first second, by simpa [scopesOverlap] using check⟩
  · rintro ⟨scenario, firstApplies, secondApplies⟩
    obtain ⟨consistent, needFirst, excludeFirst⟩ := (first.applies_iff scenario).mp firstApplies
    obtain ⟨_, needSecond, excludeSecond⟩ := (second.applies_iff scenario).mp secondApplies
    have jointConsistent : (jointScenario first second).Consistent := by
      intro fact required excluded
      rw [jointScenario, List.mem_append] at required excluded
      exact consistent fact (required.elim (needFirst fact) (needSecond fact))
        (excluded.elim (excludeFirst fact) (excludeSecond fact))
    simp only [scopesOverlap, Bool.and_eq_true, beq_iff_eq, Scope.applies_iff]
    exact ⟨⟨jointConsistent, fun _ h => List.mem_append_left _ h, fun _ h => List.mem_append_left _ h⟩,
      ⟨jointConsistent, fun _ h => List.mem_append_right _ h, fun _ h => List.mem_append_right _ h⟩⟩

/-- A direct contradiction is possible exactly when both rules refer to the
    same modeled subject, their effects clash, and some scenario activates both. -/
def canDirectlyContradict (higher lower : Rule) : Bool :=
  higher.subject == lower.subject && directClash higher.effect lower.effect &&
    scopesOverlap higher.scope lower.scope

theorem canDirectlyContradict_iff (higher lower : Rule) :
    canDirectlyContradict higher lower = true ↔
      higher.subject = lower.subject ∧ DirectClash higher.effect lower.effect ∧
      ∃ scenario, higher.scope.check scenario = .applies ∧ lower.scope.check scenario = .applies := by
  simp only [canDirectlyContradict, Bool.and_eq_true, beq_iff_eq, directClash_correct,
    scopesOverlap_iff, and_assoc]

end ColoradoLaw
