import ColoradoLaw.Community

namespace ColoradoLaw

/-- A municipal permission in excess of either state cap witnesses conflict.
    This test is limited to offenses determined to prohibit identical conduct. -/
structure Cap where
  days : Nat
  fineDollars : Nat

def Cap.allows (cap sanction : Cap) : Prop :=
  sanction.days ≤ cap.days ∧ sanction.fineDollars ≤ cap.fineDollars

theorem excess_iff (state city : Cap) :
    (∃ sanction, city.allows sanction ∧ ¬state.allows sanction) ↔
      state.days < city.days ∨ state.fineDollars < city.fineDollars := by
  constructor
  · rintro ⟨s,hcity,hstate⟩
    unfold Cap.allows at *
    omega
  · intro h
    exact ⟨city,⟨Nat.le_refl _,Nat.le_refl _⟩,by unfold Cap.allows; omega⟩

def municipalCap : Cap := ⟨364,2650⟩
def pettyCap : Cap := ⟨10,300⟩
def classTwoCap : Cap := ⟨120,750⟩

theorem petty_counterexample : municipalCap.allows ⟨11,0⟩ ∧ ¬pettyCap.allows ⟨11,0⟩ := by
  unfold Cap.allows municipalCap pettyCap
  decide

theorem classTwo_counterexample :
    municipalCap.allows ⟨121,0⟩ ∧ ¬classTwoCap.allows ⟨121,0⟩ := by
  unfold Cap.allows municipalCap classTwoCap
  decide

private def campUrl := "https://law.justia.com/cases/colorado/supreme-court/2025/24sa276.html"

private def capComparison (id city region conduct stateSection localSection : String) (stateCap : Cap) :
    Comparison :=
  let action := s!"authorize {stateCap.days + 1} days of imprisonment for {conduct}"
  let facts := [city, "2025 provisions before the court", conduct, "identical conduct under the two offenses"]
  { id := id
    title := city ++ " · penalty ceiling for " ++ conduct
    jurisdictionIds := ["08", region]
    period := "Colorado Supreme Court · December 22, 2025"
    higher := ⟨⟨"Colorado", stateSection, campUrl,
      s!"For the offense as litigated, the state caps were {stateCap.days} days and {stateCap.fineDollars} dollars."⟩,
      action,.prohibits,⟨facts,[]⟩⟩
    lower := ⟨⟨city, localSection, campUrl,
      "The provisions before the Court authorized up to 364 days in jail and a $2,650 fine."⟩,
      action,.protectedPermission,⟨facts,[]⟩⟩
    scenario := ⟨facts,[]⟩
    holding := some ⟨⟨"Colorado Supreme Court","People v. Camp, 2025 CO 64, ¶¶ 3–5, 8–17, 59–61",campUrl,
      "State caps preempt the municipal penalties to the extent they exceed the corresponding state caps for identical conduct. The Court allowed municipal prosecution to continue."⟩,true⟩
    explanation := s!"A sentence of {stateCap.days + 1} days with no fine fits the challenged municipal ceiling and exceeds the state ceiling. This is a mathematical witness to the difference. It is not a sentence imposed in the case." }

private def authorityUrl := "https://law.justia.com/cases/colorado/court-of-appeals/2026/25ca0831.html"

def commissionerRemoval : Comparison where
  id := "aurora-commissioners"
  title := "Aurora · early removal of housing commissioners"
  jurisdictionIds := ["08","place-0804000"]
  period := "Unpublished Colorado Court of Appeals decision · April 9, 2026"
  higher := ⟨⟨"Colorado","C.R.S. § 29-4-208 (2025)",authorityUrl,
    "Under the court’s reading, removal must proceed through the mayor with statutory cause, notice of charges and an opportunity to be heard."⟩,
    "end six sitting commissioners’ terms early",.prohibits,
    ⟨["sitting housing commissioners","terms not yet expired"],["statutory removal procedure followed"]⟩⟩
  lower := ⟨⟨"City of Aurora","2024 ordinance as described in ¶¶ 3–4, 29–32",authorityUrl,
    "Shortening and staggering existing terms would have ended six commissioners’ appointments early."⟩,
    "end six sitting commissioners’ terms early",.requires,⟨["Aurora","2024 ordinance applied to sitting commissioners"],[]⟩⟩
  scenario := ⟨["sitting housing commissioners","terms not yet expired","Aurora",
    "2024 ordinance applied to sitting commissioners"],["statutory removal procedure followed"]⟩
  holding := some ⟨⟨"Colorado Court of Appeals","Housing Authority of Aurora v. City of Aurora, No. 25CA0831, ¶¶ 29–34",authorityUrl,
    "The panel held that the removal provision superseded the ordinance. The decision is marked unpublished under C.A.R. 35(e)."⟩,false⟩
  explanation := "The described early removals conflicted with the state removal procedure. This unpublished decision is included for the outcome in that case. No precedential effect or later appellate disposition is assumed."

def additionalHoldings : List Comparison := [
  capComparison "westminster-theft" "Westminster" "place-0883835" "theft under $300"
    "C.R.S. §§ 18-4-401(2)(b), 18-1.3-503(1.5) (2025)"
    "Westminster Code §§ 6-3-1(A)(1), (I), 1-8-1(A)" pettyCap,
  capComparison "aurora-vehicle" "Aurora" "place-0804000" "motor vehicle trespass"
    "C.R.S. §§ 18-4-503(1)(c), (2)(b), 18-1.3-501(1)(a.5) (2025)"
    "Aurora Code §§ 94-83, 1-13(a)" classTwoCap,
  capComparison "aurora-trespass" "Aurora" "place-0804000" "third-degree trespass"
    "C.R.S. §§ 18-4-504(1)–(2), 18-1.3-503(1.5) (2025)"
    "Aurora Code §§ 94-71(a)(6), 1-13(a)" pettyCap,commissionerRemoval]

theorem judgments_checked : additionalHoldings.map Comparison.finding =
    List.replicate 4 .directContradiction := by decide

private def beaverOpinion :=
  "https://law.justia.com/cases/colorado/court-of-appeals/2025/23ca1519.html"

def beaverSolar : Comparison where
  id := "beaver-solar"
  title := "Beaver Creek Point · an addition with rooftop solar"
  period := "Unpublished Colorado Court of Appeals decision · July 24, 2025"
  jurisdictionIds := ["08","08037"]
  higher := ⟨⟨"Colorado","C.R.S. §§ 38-33.3-106.5(1.5), 38-30-168 (2024)",beaverOpinion,
    "An association may not effectively prohibit a qualifying renewable energy generation device."⟩,
    "deny an addition that would support rooftop panels",.prohibits,
    ⟨["addition includes proposed solar panels","denial effectively prohibits a qualifying renewable energy device"],[]⟩⟩
  lower := ⟨⟨"2001 Beaver Creek Point Association","Design decision described in ¶¶ 2–4, 28–30",beaverOpinion,
    "The association refused an addition that included a garage and deck. The solar equipment was not integrated with those structures."⟩,
    "deny an addition that would support rooftop panels",.protectedPermission,
    ⟨["addition includes proposed solar panels","design review of garage and deck"],[]⟩⟩
  scenario := ⟨["addition includes proposed solar panels","design review of garage and deck"],
    ["denial effectively prohibits a qualifying renewable energy device"]⟩
  supportingSources := [⟨"Colorado Court of Appeals","2001 Beaver Creek Point Ass’n v. Malahide, No. 23CA1519, ¶¶ 28–30",beaverOpinion,
    "The panel upheld the rejection of this solar claim. Other matters were remanded. The decision is unpublished."⟩]
  explanation := "The panel distinguished a denial of the addition from an effective prohibition on solar panels. With that finding as an input, the statutory bar is outside this scenario. This does not resolve the association’s other obligations."

def pawnbroker (id city region cite url : String) : Comparison where
  id := id ++ "-pawn"
  title := city ++ " · contract obligations of pawnbrokers"
  jurisdictionIds := ["08",region]
  period := "Published municipal code · 2026 C.R.S."
  higher := ⟨⟨"Colorado","C.R.S. § 29-11.9-104(3)(a)","https://olls.info/crs/crs2026-title-29.pdf",
    "A pawnbroker must not violate a contract for purchase."⟩,"pawnbroker breaches purchase contract",
    .prohibits,⟨["covered pawnbroker","contract for purchase"],[]⟩⟩
  lower := ⟨⟨city,cite,url,"The initial negative applies across the list of the pawnbroker, employees and agents."⟩,
    "pawnbroker breaches purchase contract",.prohibits,⟨[city,"covered pawnbroker","contract for purchase"],[]⟩⟩
  scenario := ⟨[city,"covered pawnbroker","contract for purchase"],[]⟩
  explanation := "Both provisions forbid the pawnbroker from breaching the contract. Reading the last noun in the local list without its opening negative would reverse the rule."

def furtherChecks : List Comparison := [beaverSolar,
  pawnbroker "springs" "Colorado Springs" "place-0816000" "City Code § 2.3.810(C)"
    "https://codelibrary.amlegal.com/codes/coloradospringsco/latest/coloradosprings_co/0-0-0-2547",
  pawnbroker "northglenn" "Northglenn" "place-0854330" "Municipal Code § 18-3-14(d)"
    "https://ecode360.com/51709162#51709237"]

theorem furtherChecks_result : furtherChecks.map Comparison.finding =
    [.disjoint,.compatibleInScenario,.compatibleInScenario] := by decide

theorem solar_missing_fact : assess beaverSolar.higher beaverSolar.lower
    ⟨beaverSolar.scenario.present, []⟩ none = .needsReview := by decide

def cityBallot : Comparison where
  id := "springs-signature"
  title := "Colorado Springs · timely signature confirmation"
  period := "Published election rules · 2026 C.R.S."
  jurisdictionIds := ["08","place-0816000"]
  higher := ⟨⟨"Colorado","C.R.S. § 31-10-910.3, signature confirmation",
    "https://olls.info/crs/crs2026-title-31.pdf",
    "The municipal election provision requires counting an otherwise valid ballot if the clerk receives timely confirmation."⟩,
    "count the challenged mail ballot",.requires,⟨["municipal election provision governs",
      "signature mismatch","otherwise valid","confirmation received five days after election"],[]⟩⟩
  lower := ⟨⟨"Colorado Springs","City Code § 5.1.121(B)",
    "https://codelibrary.amlegal.com/codes/coloradospringsco/latest/colo_spgs_co/0-0-0-6262",
    "The cited provision calls for counting an otherwise valid ballot after timely confirmation with a copy of identification."⟩,
    "count the challenged mail ballot",.requires,⟨["Colorado Springs","signature mismatch",
      "otherwise valid","confirmation received five days after election","copy of identification submitted"],[]⟩⟩
  scenario := ⟨["municipal election provision governs","Colorado Springs","signature mismatch",
      "otherwise valid","confirmation received five days after election","copy of identification submitted"],[]⟩
  explanation := "Both provisions require counting on these facts. No conclusion is drawn about missing identification or which election rules govern a particular home-rule election."

def provisionalBallot : Comparison := {
  cityBallot with
  id := "springs-provisional"
  title := "Colorado Springs · provisional and cured mail ballots"
  higher := ⟨⟨"Colorado","C.R.S. § 1-8.5-106","https://olls.info/crs/crs2026-title-01.pdf",
    "A provisional ballot must not be counted when voter registration cannot be verified."⟩,
    "count the challenged mail ballot",.prohibits,⟨["provisional ballot","registration cannot be verified"],[]⟩⟩
  scenario := ⟨cityBallot.scenario.present,["provisional ballot","registration cannot be verified"]⟩
  explanation := "The provisional-ballot prohibition has a different trigger. The example concerns a nonprovisional ballot from a verified voter who resolved a signature mismatch."
}

def dogLicense : Comparison where
  id := "springs-license"
  title := "Colorado Springs · animal license types"
  period := "Published licensing provisions · 2026 C.R.S."
  jurisdictionIds := ["08","place-0816000"]
  higher := ⟨⟨"Colorado","C.R.S. § 35-41.5-106(2)","https://olls.info/crs/crs2026-title-35.pdf",
      "The section restricts issuance of an alternative livestock farm license."⟩,
    "issue a license",.prohibits,⟨["alternative livestock farm license","a listed disqualifying condition"],[]⟩⟩
  lower := ⟨⟨"Colorado Springs","City Code § 6.8.104",
      "https://codelibrary.amlegal.com/codes/coloradospringsco/latest/coloradosprings_co/0-0-0-7181",
      "The municipal licensing text concerns dogs and cats."⟩,
    "issue a license",.requires,⟨["qualifying dog license application","fee paid"],[]⟩⟩
  scenario := ⟨["qualifying dog license application","fee paid"],["alternative livestock farm license"]⟩
  explanation := "The word license refers to different instruments. The state farm licensing condition does not apply to this city dog license."

theorem review_results : [cityBallot,provisionalBallot,dogLicense].map Comparison.finding =
    [.compatibleInScenario,.disjoint,.disjoint] := by decide

def register := additionalHoldings ++ allComparisons ++ furtherChecks ++
  [cityBallot,provisionalBallot,dogLicense]

end ColoradoLaw
