import ColoradoLaw.Meetings
import ColoradoLaw.PublicProceedings
import ColoradoLaw.DistrictArea
import ColoradoLaw.Records
import ColoradoLaw.Housing
namespace ColoradoLaw

/-- New information can fill blanks but cannot overwrite a stated fact. -/
def Extends (more base : Scenario) : Prop :=
  (∀ f, f ∈ base.present → f ∈ more.present) ∧ (∀ f, f ∈ base.absent → f ∈ more.absent)

theorem stable_applicability (rule : Scope) (x y : Scenario) (known : rule.check x = .applies)
    (growth : Extends y x) (ok : y.Consistent) : rule.check y = .applies := by
  obtain ⟨_,r,e⟩ := (rule.applies_iff x).mp known
  exact (rule.applies_iff y).mpr ⟨ok,fun f h => growth.1 f (r f h),fun f h => growth.2 f (e f h)⟩

theorem stable_direct_conflict (higher lower : Rule) (x y : Scenario) (h : Option Holding)
    (found : assess higher lower x h = .directContradiction)
    (growth : Extends y x) (ok : y.Consistent) :
    assess higher lower y h = .directContradiction := by
  obtain ⟨a,b,eq,opp⟩ := directRequiresOverlapClash _ _ _ _ found
  simp [assess, stable_applicability _ _ _ a growth ok, stable_applicability _ _ _ b growth ok,
    eq, (directClash_correct _ _).mpr opp]

def Comparison.openFacts (c : Comparison) : List String :=
  let all := jointScenario c.higher.scope c.lower.scope
  (all.present ++ all.absent).eraseDups.filter fun f =>
    !(c.scenario.present.contains f || c.scenario.absent.contains f)

def Comparison.complete (c : Comparison) (extra : Scenario) : Comparison :=
  { c with scenario := ⟨c.scenario.present ++ extra.present,c.scenario.absent ++ extra.absent⟩ }

theorem completed_extends (c : Comparison) (extra : Scenario) :
    Extends (c.complete extra).scenario c.scenario :=
  ⟨fun _ h => List.mem_append_left _ h, fun _ h => List.mem_append_left _ h⟩

def Comparison.reviews (c : Comparison) : List Finding :=
  (HOA.assignments c.openFacts).map fun choices => (c.complete choices).finding

theorem every_row_counted (c : Comparison) : c.reviews.length = 2 ^ c.openFacts.length := by
  simp [Comparison.reviews, HOA.assignment_count]

example : Housing.parkingUnknown.reviews = [.directContradiction,.disjoint] := by decide

def publishedComparisons := fullRegister ++ Collections.conflicts ++ Collections.compatible ++ Education.checks ++
    Review.checks ++ Housing.checks ++ Records.checks ++ DistrictArea.checks ++
    Meetings.checks ++ PublicProceedings.checks
end ColoradoLaw
