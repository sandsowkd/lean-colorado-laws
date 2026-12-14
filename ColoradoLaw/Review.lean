import ColoradoLaw.Education
import ColoradoLaw.References

namespace ColoradoLaw.Review

private def t25 := "https://olls.info/crs/crs2026-title-25.pdf"
private def vailUrl := "https://codelibrary.amlegal.com/codes/vailco/latest/vail_co/0-0-0-15262"
private def wp := "https://codelibrary.amlegal.com/codes/winterparkco/latest/winterpark_co/0-0-0-"
private def partitions : Source := ⟨"Colorado","C.R.S. § 25-17-505(2)(a), (3)(d)",t25,
  "A higher local fee may replace ten cents. For a fee under subsection (2), the store remits sixty percent and retains forty percent. Quarterly remittance depends on the amount collected and a local collection process."⟩
private def localPower := [Source.mk "Colorado" "C.R.S. §§ 25-17-503(13)–(14), 25-17-508" t25
  "A small store is outside the state definition. From July 1, 2024 local rules may be as stringent or more stringent. Whether a particular local program is distinct from the state fee matters."]
private def facts := ["2026 quarter","covered supermarket operating nationwide","recycled paper bags within both definitions",
  "customers without food-assistance evidence","town accepts remittances","no earlier balance","400 bags in the quarter",
  "same fee governed by state law and local ordinance"]
private def feeExclusion : Source := ⟨"Colorado","C.R.S. § 25-17-505(2)(b)",t25,
  "The fee in subsection (2)(a) does not apply when the customer provides evidence of federal or state food-assistance participation."⟩

/-- Fees expressed in cents. Cross multiplication avoids rounding assumptions. -/
def stateAllocation (total town store : Nat) :=
  5 * town = 3 * total ∧ 5 * store = 2 * total

theorem allocation_is_unique (total t₁ t₂ s₁ s₂ : Nat)
    (a : stateAllocation total t₁ s₁) (b : stateAllocation total t₂ s₂) :
    t₁ = t₂ ∧ s₁ = s₂ := by unfold stateAllocation at *; omega

theorem vail_allocation_iff (bags : Nat) :
    stateAllocation (25*bags) (10*bags) (15*bags) ↔ bags = 0 := by
  unfold stateAllocation; omega

theorem winter_park_allocation (bags : Nat) :
    stateAllocation (20*bags) (12*bags) (8*bags) := by
  unfold stateAllocation; omega

theorem vail_amounts : stateAllocation 10000 6000 4000 ∧ ¬ stateAllocation 10000 4000 6000 := by
  unfold stateAllocation; decide

def vailSplit : Comparison where
  id := "vail-split"
  title := "Vail · division of the carryout bag fee"
  period := "Conditional application of state fee allocation · 2026"
  jurisdictionIds := ["08","place-0880040"]
  higher := ⟨partitions,"remit just $40 of the $100 to the town",.prohibits,⟨facts,[]⟩⟩
  lower := ⟨⟨"Vail","Town Code § 5-13-4(A), (F)–(G)",vailUrl,
   "The town sets a 25-cent fee, allows the store to retain 15 cents for listed purposes and directs payment of the remaining 10 cents to the town."⟩,
    "remit just $40 of the $100 to the town",.requires,⟨"store retains the stated 15 cents" :: facts,[]⟩⟩
  scenario := ⟨"store retains the stated 15 cents" :: facts,[]⟩
  explanation := "For 400 covered bags at 25 cents, state law allocates $60 to the town and $40 to the store. Vail’s published split gives the town $40 and the store $60. This is a $20 shortfall if both provisions govern the same fee. Verify how the town treats local fees and whether later instructions supersede this wording."
  supportingSources := localPower

def vailPrice : Comparison := { vailSplit with
  id := "vail-price"
  title := "Vail · charging 25 cents for a covered paper bag"
  higher := ⟨partitions,"charge the locally increased 25-cent fee",.exemption,⟨facts,[]⟩⟩
  lower := ⟨⟨"Vail","Town Code § 5-13-4(A)",vailUrl,"The town sets a fee of 25 cents per covered carryout bag."⟩,
    "charge the locally increased 25-cent fee",.requires,⟨facts,[]⟩⟩
  scenario := ⟨facts,[]⟩
  explanation := "The state expressly allows a local increase above ten cents. The amount charged is a separate question from the division of proceeds." }

def winterSplit : Comparison := { vailSplit with
  id := "winter-split"
  title := "Winter Park · sixty percent remittance"
  jurisdictionIds := ["08","place-0885705"]
  higher := ⟨partitions,"remit $48 from $80 collected",.requires,⟨facts,[]⟩⟩
  lower := ⟨⟨"Winter Park","Town Code § 3-8-3(A)",wp ++ "1202","The store must remit sixty percent of the disposable bag fees collected."⟩,
    "remit $48 from $80 collected",.requires,⟨facts,[]⟩⟩
  scenario := ⟨facts,[]⟩
  explanation := "For 400 qualifying bags sold at 20 cents each, both rules yield $48 to the town. The amount collected exceeds the small quarterly balance threshold."
  supportingSources := ⟨"Winter Park","Town Code § 3-8-2(A)",wp ++ "1197",
    "The code sets a 20-cent disposable bag fee."⟩ :: localPower }

private def benefit := ["covered store","one qualifying recycled paper bag",
  "customer shows proof of participation in a federal food assistance program"]
def vailBenefit : Comparison := { vailSplit with
  id := "vail-benefit"
  title := "Vail · food assistance exemption"
  higher := ⟨feeExclusion,"apply the fee exemption",.requires,⟨benefit,[]⟩⟩
  lower := ⟨⟨"Vail","Town Code § 5-13-4(E)",vailUrl,"The fee shall not apply to customers who provide proof of participation."⟩,
    "apply the fee exemption",.requires,⟨benefit,[]⟩⟩
  scenario := ⟨benefit,[]⟩
  explanation := "The customer has provided proof and neither fee applies under these readings." }

def winterBenefit : Comparison := { vailBenefit with
  id := "winter-benefit"
  title := "Winter Park · discretionary food assistance waiver"
  period := "Town wording and scope of the charge unresolved"
  jurisdictionIds := ["08","place-0885705"]
  lower := ⟨⟨"Winter Park","Town Code § 3-8-5",wp ++ "1225","A retail or food store may waive the fee if the customer presents qualifying evidence."⟩,
    "apply the fee exemption",.prohibits,⟨"store demands the same state-governed fee despite proof" :: benefit,[]⟩⟩
  explanation := "The town says a store may waive the charge. Colorado makes its specified fee inapplicable on proof. A store could honor the exemption under both. Check whether any charge demanded is the state-governed fee or an independent local obligation."
  supportingSources := ⟨"Winter Park","Town Code § 3-8-2(A), (D)",wp ++ "1197",
    "The general payment rule directs readers to § 3-8-5 for exemptions."⟩ :: localPower }

private def definition (id city region citation url reading : String) (cap : Nat) : Comparison :=
  let f := ["single dwelling","unrelated adults living as one housekeeping unit",
    "no special residential program or use category","kinship alone changes the definition"]
  { id := "definition-" ++ id
    title := city ++ " · definition of family"
    jurisdictionIds := ["08",region]
    period := "Definition located · application as an occupancy limit unconfirmed"
    higher := ⟨johnstown.higher.source,"limit occupancy on kinship alone",.prohibits,
      ⟨"HOME Act governs" :: f,["demonstrated safety basis","affordable housing program"]⟩⟩
    lower := ⟨⟨city,citation,url,reading⟩,"limit occupancy on kinship alone",.requires,
      ⟨"zoning provision applies the definition as a binding one-family occupancy limit" :: f,[]⟩⟩
    scenario := ⟨f,["demonstrated safety basis","affordable housing program"]⟩
    explanation := s!"Test {cap+1} unrelated adults against the same number of siblings. The siblings fit the related-person branch. The unrelated adults exceed the ordinary {cap}-person cap. A definition alone does not establish an occupancy ceiling. Check the operative use restriction, statutory priority and any special categories before drawing a conclusion." }

def yuma := definition "yuma" "Yuma County" "08125" "County Code § 17.03.302"
  "https://codelibrary.amlegal.com/codes/yumaco/latest/yuma_co/0-0-0-4370"
  "The family definition permits up to four unrelated people. The single-family dwelling definition describes a building used exclusively for one family." 4

def frederick := definition "frederick" "Frederick" "place-0828360" "Land Use Code § 1.15"
  "https://frederick.municipal.codes/LUC/1.15(1)#1.15"
  "One alternative allows three unrelated people. Other alternatives address two adults and children or a qualifying nonprofit household, both outside this example." 3

def granby : Comparison := { definition "granby" "Granby" "place-0831605" "Town Code § 16.10.020"
  "https://ecode360.com/48018455#48018457"
  "One branch describes up to six unrelated people. The separate disability-related provision and listed non-household uses are excluded here." 6 with
  supportingSources := [⟨"Granby","Town Code § 16.60.010","https://ecode360.com/48018810#48018811",
    "The mobile home district statement of intent describes one family per unit. Intent alone does not prove a binding occupancy rule."⟩] }

theorem conditional_definitions :
    [yuma,frederick,granby].all (fun c => c.finding == .needsReview &&
        assess c.higher c.lower (jointScenario c.higher.scope c.lower.scope) none == .directContradiction) = true := by decide

/-- A textual loop between citations need not be a cycle between simultaneous
    duties. The program treats distinct legal questions as separate variables. -/
-- A closed interval over-approximates the temporary filing window. Whether
-- December 31 is included cannot affect the disjointness result.
def refundException (ymd : Nat) := decide (20160810 ≤ ymd ∧ ymd ≤ 20161231)
def ordinaryRefund (ymd : Nat) := decide (20170101 ≤ ymd)

theorem refund_periods_disjoint (ymd : Nat) :
    ¬ (refundException ymd = true ∧ ordinaryRefund ymd = true) := by
  simp [refundException,ordinaryRefund]; omega

theorem different_questions (testA testB : Bool) :
    ∃ responses : Bool → Bool, responses false = testA ∧ responses true = testB :=
  ⟨fun q => if q then testB else testA,rfl,rfl⟩

private def scopeReview (id name period fact other subject note : String) (a b : Source) : Comparison :=
  { id := "screen-" ++ id, title := name, period := period, jurisdictionIds := ["08"]
    higher := ⟨a,subject,.requires,⟨[fact],[]⟩⟩
    lower := ⟨b,subject,.prohibits,⟨[other],[]⟩⟩
    scenario := ⟨[fact],[other]⟩, explanation := note }

private def statute (n cite reading : String) : Source :=
  ⟨"Colorado","C.R.S. § " ++ cite,"https://olls.info/crs/crs2026-title-" ++ n ++ ".pdf",reading⟩

def refund := scopeReview "refund" "Housing authority refunds · different dates"
  "Temporary window in 2016 and general rule from 2017"
  "claim in January 2017" "claim during the special 2016 window" "apply ordinary statutory claims procedure"
  "Section 29-4-227(2) both overrides and incorporates § 39-26-703(2)(d). Those instructions concern different filing periods. The temporary exception does not extend into January 2017."
  (statute "29" "29-4-227(2), final sentence" "Claims from January 1, 2017 are subject to the ordinary provision.")
  (statute "29" "29-4-227(2), temporary exception" "The earlier sentence provides a 2016 exception to the ordinary procedure.")

def recusal := scopeReview "judge" "Judicial disqualification · different predicates"
  "People v. Julien (2002) and Casper v. Pitkin (2025, unpublished)"
  "no reasonable inference of probable prejudice and no other disqualification"
  "bias will in all probability prevent fair treatment" "judge presides over the case"
  "The earlier opinion discusses probable prejudice. The later opinion quotes a duty to sit unless the facts permit the specified inference. A phrase match drops those conditions. Assuming established disqualifying bias would support a reasonable inference, the two predicates cannot both hold."
  ⟨"Colorado Court of Appeals","Casper v. Pitkin, 24CA0719, ¶ 14","https://law.justia.com/cases/colorado/court-of-appeals/2025/24ca0719.html",
   "The quoted duty to preside is qualified by a reasonable inference of probable prejudice."⟩
  ⟨"Colorado Supreme Court","People v. Julien, 01SC85","https://law.justia.com/cases/colorado/supreme-court/2002/01sc85-0.html",
   "A judge must not preside if bias will in all probability prevent fair treatment."⟩

theorem bias_disjoint (probable inferred : Prop) (visible : probable → inferred) :
    ¬ (probable ∧ ¬ inferred) := fun h => h.2 (visible h.1)

/-- Separate the four questions posed by the remaining two citation pairs.
    No conclusion about substantive compliance is inferred from different
    statutory labels. Each check assumes the described readings. -/
inductive Question where
  | testProcedure | certificateDuration | sharingLicense | locationPermit
  deriving DecidableEq, Repr

def questions (sectionRef : String) : Option Question :=
  match sectionRef with
  | "42-4-309(3)(b)@2027-07-01" => some .testProcedure
  | "42-4-310 (24 months)" => some .certificateDuration
  | "44-3-301(3)(a)(I)" => some .sharingLicense
  | "44-3-402(7)(a)(I)(B)" => some .locationPermit
  | _ => none

theorem scope_distinctions :
    questions "42-4-309(3)(b)@2027-07-01" ≠ questions "42-4-310 (24 months)" ∧
    questions "44-3-301(3)(a)(I)" ≠ questions "44-3-402(7)(a)(I)(B)" := by decide

def checks := [vailSplit,vailPrice,winterSplit,vailBenefit,winterBenefit,yuma,frederick,granby,refund,recusal]

theorem outcomes : checks.map Comparison.finding =
    [.directContradiction,.compatibleInScenario,.compatibleInScenario,.compatibleInScenario,
     .needsReview,.needsReview,.needsReview,.needsReview,.disjoint,.disjoint] := by decide

end ColoradoLaw.Review
