import Lean

namespace ColoradoLaw

/-- Protected permission requires an affirmative legal authorization that displaces a ban.
    An exception to one prohibition can coexist with another source's prohibition. -/
inductive Effect where
  | requires | prohibits | protectedPermission | exemption | stateObjective
  | wageFloor (hourlyCents : Nat)
  deriving DecidableEq, Repr

inductive Finding where
  | directContradiction | operationalConflict | regulatoryGap | compatibleInScenario | disjoint | needsReview
  deriving DecidableEq, Repr

inductive Applicability where
  | applies | excluded | unresolved
  deriving DecidableEq, Repr

structure Scope where
  required : List String
  excluded : List String := []
  deriving Repr

structure Scenario where
  present : List String
  absent : List String
  deriving Repr

/-- Missing facts stay unresolved. Conflicting inputs stay unresolved even when
    they would otherwise appear to establish a rule's applicability. -/
def Scope.check (scope : Scope) (facts : Scenario) : Applicability :=
  if facts.present.any (fun item => facts.absent.contains item) then .unresolved
  else if scope.required.any (fun item => facts.absent.contains item) ||
      scope.excluded.any (fun item => facts.present.contains item) then .excluded
  else if scope.required.all (fun item => facts.present.contains item) &&
      scope.excluded.all (fun item => facts.absent.contains item) then .applies
  else .unresolved

def DirectClash (a b : Effect) : Prop :=
  (a = .prohibits ∧ (b = .requires ∨ b = .protectedPermission)) ∨
  (b = .prohibits ∧ (a = .requires ∨ a = .protectedPermission))

def directClash (a b : Effect) : Bool :=
  (a == .prohibits && (b == .requires || b == .protectedPermission)) ||
  (b == .prohibits && (a == .requires || a == .protectedPermission))

theorem directClash_correct (a b : Effect) : directClash a b = true ↔ DirectClash a b := by
  cases a <;> cases b <;> simp [directClash, DirectClash]

/-- A cent-denominated hourly wage satisfies both applicable lower bounds
    exactly when it meets the higher one. -/
theorem wageFloors_equivalent (paid stateFloor localFloor : Nat) :
    (stateFloor ≤ paid ∧ localFloor ≤ paid) ↔ max stateFloor localFloor ≤ paid := by
  exact Nat.max_le.symm

structure Source where
  authority : String
  citation : String
  url : String
  reading : String
  deriving Repr

structure Rule where
  source : Source
  subject : String
  effect : Effect
  scope : Scope
  deriving Repr

/-- A material impediment is a documented judicial finding for a given scenario. -/
structure Holding where
  source : Source
  materialImpediment : Bool
  deriving Repr

def assess (higher lower : Rule) (scenario : Scenario) (holding : Option Holding) : Finding :=
  match higher.scope.check scenario, lower.scope.check scenario with
  | .excluded, _ | _, .excluded => .disjoint
  | .unresolved, _ | _, .unresolved => .needsReview
  | .applies, .applies =>
    if higher.subject != lower.subject then .needsReview
    else if directClash higher.effect lower.effect then .directContradiction
    else if higher.effect == .stateObjective && lower.effect == .prohibits then
      if holding.any Holding.materialImpediment then .operationalConflict else .needsReview
    else .compatibleInScenario

theorem directRequiresOverlapClash (higher lower : Rule) (scenario : Scenario)
    (holding : Option Holding) (result : assess higher lower scenario holding = .directContradiction) :
    higher.scope.check scenario = .applies ∧ lower.scope.check scenario = .applies ∧
      higher.subject = lower.subject ∧ DirectClash higher.effect lower.effect := by
  cases hs : higher.scope.check scenario <;> cases ls : lower.scope.check scenario <;>
    simp only [assess, hs, ls] at result <;> try contradiction
  refine ⟨rfl, rfl, ?_, ?_⟩
  · split at result
    · contradiction
    · simpa using ‹¬(higher.subject != lower.subject) = true›
  · split at result
    · contradiction
    · split at result
      · exact (directClash_correct _ _).mp (by assumption)
      · split at result
        · split at result <;> contradiction
        · contradiction

end ColoradoLaw
