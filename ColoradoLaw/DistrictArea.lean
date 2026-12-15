import ColoradoLaw.Cases

namespace ColoradoLaw.DistrictArea

/- C.R.S. § 32-9-106.1. Inclusion for the RTD mapping duty is distinct
   from final taxing jurisdiction or parcel-level survey evidence. -/

structure Split where
  inside : Nat
  total : Nat
  valid : inside ≤ total
  positive : total > 0

/-- The two area measurements have the same unit. Multiplying instead of
    rounding a percentage preserves the threshold for odd totals. -/
def includePart (p : Split) := decide (p.total ≤ 2*p.inside)
def omitPart (p : Split) := decide (2*p.inside < p.total)

theorem complementary (p : Split) : includePart p = !omitPart p := by
  apply Bool.eq_iff_iff.mpr; simp [includePart,omitPart]

theorem unique_instruction (p : Split) :
    ∃ answer : Bool, (includePart p = true → answer = true) ∧
       (omitPart p = true → answer = false) ∧
       ∀ b : Bool, (includePart p = true → b = true) → (omitPart p = true → b = false) → b = answer := by
  refine ⟨includePart p,id,?_,?_⟩
  · intro h; simp [complementary,h]
  · intro b hi ho; rw [complementary] at *
    cases h : omitPart p <;> simp_all

theorem threshold (p : Split) :
    includePart p = true ↔ (p.total + 1)/2 ≤ p.inside := by
  simp [includePart]; omega

theorem exact_half (p : Split) (h : 2*p.inside = p.total) :
    includePart p = true ∧ omitPart p = false := by simp [includePart,omitPart,h]

/-- § 106.1(1). The flags encode an applicable addition or removal,
    with later boundary changes already resolved. -/
def baseArea (onJulyFirst2007 laterAddition removed : Bool) :=
  (onJulyFirst2007 || laterAddition) && !removed

theorem removal_controls (a b : Bool) : baseArea a b true = false := by simp [baseArea]

/-- Both district-wide and county descriptions take precedence over maps.
    A missing description is deliberately left unresolved. -/
def official (map written : Option Bool) : Option Bool := do
  let w ← written
  if map == some w then map else some w

theorem controls (map written : Option Bool) : official map written = written := by
  cases written with
  | none => rfl
  | some w =>
    cases map with
    | none => rfl
    | some m => cases m <;> cases w <;> rfl

structure Update where
  mapDay : Option Nat
  writingDay : Option Nat

/-- Ordinals are offsets after the trigger. The caller supplies the last
    allowable day, nominally 30, after applying any governing calendar rule. -/
def Update.bothBy (u : Update) (day : Nat) :=
  match u.mapDay, u.writingDay with
  | some m,some w => decide (max m w ≤ day)
  | _,_ => false

theorem update_test (u : Update) (d : Nat) : u.bothBy d = true ↔
    ∃ m w, u.mapDay = some m ∧ u.writingDay = some w ∧ m ≤ d ∧ w ≤ d := by
  unfold Update.bothBy
  cases u.mapDay <;> cases u.writingDay <;> simp [Nat.max_le]

/-- A necessary condition for additional area, not a claim of sufficiency.
    The subsection (2) update barrier concerns inclusions, not removals. -/
def addedAreaBarrier (u : Update) (day : Nat) (effective : Bool) :=
  effective = true → u.bothBy day = true

theorem no_map_yet (u : Update) (d : Nat) (h : u.mapDay = none) :
    ¬ addedAreaBarrier u d true := by simp [addedAreaBarrier,Update.bothBy,h]

theorem later_update (m w d : Nat) :
    addedAreaBarrier ⟨some m,some w⟩ d true ↔ m ≤ d ∧ w ≤ d := by
  simp [addedAreaBarrier,update_test]

example : (Update.mk (some 27) (some 31)).bothBy 30 = false ∧
    addedAreaBarrier ⟨some 27,some 31⟩ 31 true := by
  simp [addedAreaBarrier,Update.bothBy]; decide

/-- C.R.S. § 24-75-302(1)(b). Classify a posting from the perspective of
    the capital construction fund, not an entire chain of transactions. -/
inductive Flow where
  | credit | outgoingTransfer | expenditure
  deriving DecidableEq

def includeInSpending (startYear : Nat) (event : Flow) : Option Bool :=
  if startYear ≤ 1991 then none else some (event == .credit)

theorem later_year (year : Nat) (h : year ≥ 1992) :
    includeInSpending year .credit = some true ∧
    includeInSpending year .outgoingTransfer = some false ∧
    includeInSpending year .expenditure = some false := by
  simp [includeInSpending,show ¬year ≤ 1991 by omega]

theorem no_double_count (year : Nat) (h : year ≥ 1992) (f : Flow) :
    includeInSpending year f = some false ↔ f = .outgoingTransfer ∨ f = .expenditure := by
  cases f <;> simp [includeInSpending,show ¬year ≤ 1991 by omega]

private def rt := "https://olls.info/crs/crs2026-title-32.pdf"
private def funds := "https://olls.info/crs/crs2026-title-24.pdf"
private def half := "at least half of this subdivided parcel lies inside the district"
private def posting := "this posting credits the capital construction fund"
private def fiscal := "fiscal year after 1991–92"

def parcel : Comparison where
  id := "rtd-share"
  title := "Regional Transportation District · exactly half of a lot"
  period := "One statute · two complementary instructions"
  jurisdictionIds := ["08","special-64116"]
  higher := ⟨⟨"Colorado","C.R.S. § 32-9-106.1(2)(b)(III)",rt,
      "Include subdivided parcels, tracts or lots lying at least 50% within the district."⟩,
    "include this subdivided lot in the district description",.requires,⟨[half],[]⟩⟩
  lower := ⟨⟨"Colorado","C.R.S. § 32-9-106.1(2)(b)(IV)",rt,
      "Exclude subdivided parcels, tracts or lots lying less than 50% within the district."⟩,
    "include this subdivided lot in the district description",.prohibits,⟨[],[half]⟩⟩
  scenario := ⟨[half,"50 of 100 equal area units inside"],[]⟩
  explanation := "Exactly half falls on the inclusion side. The two instructions cover opposite sides of a threshold. The atlas map lacks the precision for a parcel determination."
  supportingSources := [⟨"Colorado","C.R.S. § 32-9-106.1(2)(a), (3)(a)",rt,
      "The written description controls when it differs from the map, both district-wide and for a county."⟩]

def capital : Comparison where
  id := "capital-spending"
  title := "Capital construction fund · deposits and withdrawals"
  period := "One statute · fiscal years after 1991–92"
  jurisdictionIds := ["08"]
  higher := ⟨⟨"Colorado","C.R.S. § 24-75-302(1)(b)(I)",funds,
    "For purposes of section 24-77-103, count money credited to this fund in a subsequent fiscal year."⟩,
    "include this posting in state fiscal year spending",.requires,⟨[fiscal,posting],[]⟩⟩
  lower := ⟨⟨"Colorado","C.R.S. § 24-75-302(1)(b)(II)",funds,
    "Do not count money transferred or spent from the fund in those years."⟩,
    "include this posting in state fiscal year spending",.prohibits,⟨[fiscal,"outgoing transfer or expenditure"],[posting]⟩⟩
  scenario := ⟨[fiscal,posting],["outgoing transfer or expenditure"]⟩
  explanation := "The same dollars can arrive and later leave. The statutory instructions apply to separate postings viewed from the fund’s side. The wording match missed the direction of flow."

def checks := [parcel,capital]

theorem disjoint_scopes :
    scopesOverlap parcel.higher.scope parcel.lower.scope = false ∧
    scopesOverlap capital.higher.scope capital.lower.scope = false := by decide

theorem reviewed : checks.map Comparison.finding = [.disjoint,.disjoint] := by decide

end ColoradoLaw.DistrictArea
