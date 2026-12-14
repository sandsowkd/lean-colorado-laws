import ColoradoLaw.Overlap

namespace ColoradoLaw

structure Comparison where
  id : String
  title : String
  jurisdictionIds : List String
  period : String
  higher : Rule
  lower : Rule
  scenario : Scenario
  holding : Option Holding := none
  minimumStringency : Option Source := none
  explanation : String
  supportingSources : List Source := []
  deriving Repr

/-- A local exception can leave a textual gap against an express state
    minimum without conferring a protected permission on the regulated actor. -/
def Comparison.hasRegulatoryGap (comparison : Comparison) : Bool :=
  comparison.minimumStringency.isSome &&
    comparison.higher.subject == comparison.lower.subject &&
    comparison.higher.effect == .prohibits &&
    comparison.lower.effect == .exemption &&
    comparison.higher.scope.check comparison.scenario == .applies &&
    comparison.lower.scope.check comparison.scenario == .applies

theorem Comparison.hasRegulatoryGap_iff (comparison : Comparison) :
    comparison.hasRegulatoryGap = true ↔
      comparison.minimumStringency.isSome = true ∧
      comparison.higher.subject = comparison.lower.subject ∧
      comparison.higher.effect = .prohibits ∧ comparison.lower.effect = .exemption ∧
      comparison.higher.scope.check comparison.scenario = .applies ∧
      comparison.lower.scope.check comparison.scenario = .applies := by
  simp only [Comparison.hasRegulatoryGap, Bool.and_eq_true, beq_iff_eq, and_assoc]

def Comparison.finding (comparison : Comparison) : Finding :=
  if comparison.hasRegulatoryGap then .regulatoryGap
  else assess comparison.higher comparison.lower comparison.scenario comparison.holding

private def title25 := "https://olls.info/crs/crs2026-title-25.pdf"
private def adc := "https://www.bvsd.org/about/board-of-education/policies/policy/~board/a-policies/post/adc"
private def boco := "https://assets.bouldercounty.gov/wp-content/uploads/2021/05/Ordinance-2021-1-smoking-regulations.pdf"
private def longmontOpinion := "https://cases.justia.com/colorado/supreme-court/2016-15sc667.pdf"
private def fortCollinsOpinion := "https://cases.justia.com/colorado/supreme-court/2016-15sc668.pdf"

def boulderValley : Comparison where
  id := "bvsd-tobacco"
  title := "Tobacco use on Boulder Valley school property"
  jurisdictionIds := ["08", "school-0802490"]
  period := "2026 C.R.S. and policy revised December 11, 2018"
  higher := ⟨⟨"Colorado", "C.R.S. § 25-14-103.5(3)(a)(I), (4)", title25,
    "District boards must adopt and enforce a prohibition on tobacco use on school property. Subsection (4) excludes limited classroom demonstrations of tobacco hazards."⟩,
    "tobacco use", .prohibits, ⟨["school property", "visitor smoking tobacco"], ["limited classroom demonstration"]⟩⟩
  lower := ⟨⟨"Boulder Valley School District", "Board Policy ADC", adc,
    "The published policy prohibits smoking and other tobacco or nicotine use by staff, students and members of the public on school property."⟩,
    "tobacco use", .prohibits, ⟨["school property", "visitor smoking tobacco", "Boulder Valley school property"], []⟩⟩
  scenario := ⟨["school property", "visitor smoking tobacco", "Boulder Valley school property"],
    ["limited classroom demonstration"]⟩
  explanation := "Both provisions call for prohibiting a visitor from smoking tobacco on Boulder Valley school property in the stated scenario. The state provision is modeled as the required content of district policy. Other products, possession, remedies and school demonstrations are outside this comparison."

def boulderCounty : Comparison where
  id := "boulder-retail-smoking"
  title := "Smoking inside a Boulder County tobacco shop"
  jurisdictionIds := ["08", "08013"]
  period := "2026 C.R.S. and Boulder County Ordinance 2021-1"
  higher := ⟨⟨"Colorado", "C.R.S. § 25-14-205(1)(d)", title25,
    "Part 2 generally exempts retail tobacco businesses, with the requirements and penalties under § 25-14-204(3) preserved."⟩,
    "smoking inside a retail tobacco business", .exemption, ⟨["qualifying retail tobacco business", "interior smoking"], ["applies under § 25-14-204(3)"]⟩⟩
  lower := ⟨⟨"Boulder County", "Ordinance 2021-1, § 3(a)(i)(16)", boco,
    "The county ordinance includes retail tobacco businesses among covered indoor public places where smoking is prohibited."⟩,
    "smoking inside a retail tobacco business", .prohibits, ⟨["qualifying retail tobacco business", "interior smoking", "unincorporated Boulder County"], []⟩⟩
  scenario := ⟨["qualifying retail tobacco business", "interior smoking", "unincorporated Boulder County"],
    ["applies under § 25-14-204(3)"]⟩
  explanation := "The state's exception removes its own general prohibition for this scenario. The county prohibition can apply alongside that exception because § 25-14-207 preserves otherwise applicable smoking restrictions and authorizes local smoking regulations."
  supportingSources := [⟨"Colorado", "C.R.S. § 25-14-207(1), (2)", title25,
    "Part 2 does not authorize smoking where another applicable law restricts it. Subsection (2) authorizes covered local regulations."⟩]

def longmont : Comparison where
  id := "longmont-fracking"
  title := "Longmont’s hydraulic fracturing ban"
  jurisdictionIds := ["08", "place-0845970"]
  period := "Historical · decided May 2, 2016"
  higher := ⟨⟨"Colorado", "Former Oil and Gas Conservation Act and commission rules", longmontOpinion,
    "The then-current state regulatory scheme recognized and regulated the technique and the handling of its wastes. See 2016 CO 29, ¶¶ 50–54."⟩,
    "hydraulic fracturing and waste operations", .stateObjective, ⟨["former state scheme", "Longmont city limits"], []⟩⟩
  lower := ⟨⟨"City of Longmont", "Longmont Charter art. XVI, as litigated", longmontOpinion,
    "The charter amendment banned fracking and storage and disposal of fracking wastes within the city."⟩,
    "hydraulic fracturing and waste operations", .prohibits, ⟨["Longmont city limits", "charter ban as litigated"], []⟩⟩
  scenario := ⟨["former state scheme", "Longmont city limits", "charter ban as litigated"], []⟩
  holding := some ⟨⟨"Colorado Supreme Court", "City of Longmont v. Colo. Oil & Gas Ass’n, 2016 CO 29, ¶¶ 42, 50–54",
    longmontOpinion, "The Court held that the complete ban materially impeded the state interest and was preempted by operational conflict."⟩, true⟩
  explanation := "Lean verifies the classification using the Colorado Supreme Court’s recorded material-impediment finding under the statutory regime litigated in 2016."

def fortCollins : Comparison where
  id := "fort-collins-fracking"
  title := "Fort Collins’s five-year fracking moratorium"
  jurisdictionIds := ["08", "place-0827425"]
  period := "Historical · decided May 2, 2016"
  higher := ⟨⟨"Colorado", "Former Oil and Gas Conservation Act and commission rules", fortCollinsOpinion,
    "Under the then-current state scheme, the Court found an interest in the efficient and responsible development of oil and gas. See 2016 CO 28, ¶¶ 27–30."⟩,
    "hydraulic fracturing and waste storage", .stateObjective, ⟨["former state scheme", "Fort Collins city limits"], []⟩⟩
  lower := ⟨⟨"City of Fort Collins", "Citizen-initiated ordinance (2013); former Fort Collins Code § 12-135", fortCollinsOpinion,
    "The voter-initiated measure imposed a five-year moratorium on fracking and storage of its waste products within the city."⟩,
    "hydraulic fracturing and waste storage", .prohibits, ⟨["Fort Collins city limits", "five-year moratorium as litigated"], []⟩⟩
  scenario := ⟨["former state scheme", "Fort Collins city limits", "five-year moratorium as litigated"], []⟩
  holding := some ⟨⟨"Colorado Supreme Court", "City of Fort Collins v. Colo. Oil & Gas Ass’n, 2016 CO 28, ¶¶ 30, 39–40",
    fortCollinsOpinion, "The Court held the five-year moratorium preempted by operational conflict and reserved the question of a materially shorter moratorium."⟩, true⟩
  explanation := "Lean verifies the classification using the Court’s recorded holding about the five-year moratorium under the state law in effect for that case."

def blackHawk : Comparison where
  id := "black-hawk-bicycles"
  title := "Black Hawk’s bicycle ban on Gregory Street"
  jurisdictionIds := ["08", "place-0807025"]
  period := "Historical · decided February 4, 2013"
  higher := ⟨⟨"Colorado", "Former C.R.S. §§ 42-4-109(11), 42-4-110(1), 42-4-111(1)(h)",
    "https://cases.justia.com/colorado/supreme-court/11sc536.pdf?ts=1462305983",
    "The Court read state traffic law to protect travel by bicycle against local bans unless a suitable alternate bikeway meets the statutory conditions."⟩,
    "bicycle travel on Gregory Street", .protectedPermission,
    ⟨["state traffic law as litigated", "Gregory Street"], ["suitable alternate bikeway"]⟩⟩
  lower := ⟨⟨"City of Black Hawk", "Black Hawk Municipal Code § 8-111 and Ordinance 2010-3, as litigated",
    "https://cases.justia.com/colorado/supreme-court/11sc536.pdf?ts=1462305983",
    "The city prohibited riding bicycles on streets designated by the city manager, including Gregory Street."⟩,
    "bicycle travel on Gregory Street", .prohibits, ⟨["Gregory Street", "municipal ban as litigated"], []⟩⟩
  scenario := ⟨["state traffic law as litigated", "Gregory Street", "municipal ban as litigated"],
    ["suitable alternate bikeway"]⟩
  holding := some ⟨⟨"Colorado Supreme Court", "Webb v. City of Black Hawk, 2013 CO 9, ¶¶ 43–46",
    "https://cases.justia.com/colorado/supreme-court/11sc536.pdf?ts=1462305983",
    "The Court held the ordinance preempted where the city failed to provide a suitable alternate route."⟩, true⟩
  explanation := "The modeled municipal ban prohibits what the state traffic law protected on Gregory Street in the absence of a suitable alternate bikeway. The statute, ordinance and facts are those litigated in Webb."

private def coloradoWage2026 := 1516
private def boulderCountyWage2026 := 1682

def boulderCountyWages : Comparison where
  id := "boulder-minimum-wage"
  title := "Colorado and Boulder County minimum wages"
  jurisdictionIds := ["08", "08013"]
  period := "Calendar year 2026"
  higher := ⟨⟨"Colorado", "Colo. Const. art. XVIII, § 15; C.R.S. § 8-6-101(3)",
    "https://olls.info/crs/crs2026-title-08.pdf",
    "Colorado imposes a statewide wage floor and expressly permits higher local minimum wages under the conditions in § 8-6-101(3)."⟩,
    "gross hourly wages for covered non-tipped employee", .wageFloor coloradoWage2026,
    ⟨["2026", "covered non-tipped employee"], []⟩⟩
  lower := ⟨⟨"Boulder County", "Ordinance 2025-001, § III(2)(a)",
    "https://assets.bouldercounty.gov/wp-content/uploads/2025/11/Ordinance-2025-1-Amending-Local-Minimum-Wage.pdf",
    "The ordinance sets the county minimum at $16.82 beginning January 1, 2026."⟩,
    "gross hourly wages for covered non-tipped employee", .wageFloor boulderCountyWage2026,
    ⟨["2026", "covered non-tipped employee", "four or more hours of work in a week", "unincorporated Boulder County"], []⟩⟩
  scenario := ⟨["2026", "covered non-tipped employee", "four or more hours of work in a week", "unincorporated Boulder County"], []⟩
  explanation := "The $16.82 county floor and $15.16 statewide floor are compatible. For the stated employee and work location, an hourly wage of at least $16.82 satisfies both modeled floors. The comparison uses the ordinance’s explicit 2026 rate."
  supportingSources := [⟨"U.S. Department of Labor", "State Minimum Wage Laws, Colorado",
    "https://www.dol.gov/agencies/whd/minimum-wage/state", "The published Colorado basic minimum wage is $15.16 per hour."⟩,
    ⟨"Colorado", "Colo. Const. art. XVIII, § 15",
    "https://olls.info/crs/crs2026-title-00.pdf", "The constitutional provision establishes a wage floor with annual inflation adjustments."⟩]

def northglennHotelSmoking : Comparison where
  id := "northglenn-hotel-smoking"
  title := "Northglenn’s hotel-room smoking exception"
  jurisdictionIds := ["08", "place-0854330"]
  period := "2026 C.R.S. and published Northglenn code"
  higher := ⟨⟨"Colorado", "C.R.S. §§ 25-14-204(1)(dd), 25-14-205", title25,
    "Colorado prohibits smoking in hotel and motel rooms. The scenario excludes the separately listed statutory exceptions."⟩,
    "smoking in an ordinary hotel guest room", .prohibits,
    ⟨["ordinary hotel guest room", "room rented to a guest"], ["state statutory exception"]⟩⟩
  lower := ⟨⟨"City of Northglenn", "Northglenn Municipal Code § 9-14-5(1)(c)",
    "https://ecode360.com/51681925#51682010",
    "The city’s published code exempts rented hotel and motel rooms from its local restriction if no more than 25% of the rooms are designated for smoking."⟩,
    "smoking in an ordinary hotel guest room", .exemption,
    ⟨["ordinary hotel guest room", "room rented to a guest", "Northglenn", "hotel designates at most 25% of its rooms for smoking", "room designated for smoking"], []⟩⟩
  scenario := ⟨["ordinary hotel guest room", "room rented to a guest", "Northglenn",
    "hotel designates at most 25% of its rooms for smoking", "room designated for smoking"],
    ["state statutory exception"]⟩
  minimumStringency := some ⟨"Colorado", "C.R.S. § 25-14-207(2)(a)(I)", title25,
    "Local smoking regulations cannot be less stringent than Part 2, subject to specified entryway exceptions."⟩
  explanation := "The published municipal exemption is less stringent in this hotel-room scenario. The state prohibition still applies. This is a comparison of published provisions and does not rely on a judicial holding about Northglenn."

def glendaleBuildingSmoking : Comparison where
  id := "glendale-buildings-smoking"
  title := "Smoking inside a Glendale municipal library"
  jurisdictionIds := ["08", "place-0830340"]
  period := "2026 C.R.S. and published Glendale code"
  higher := ⟨⟨"Colorado", "C.R.S. § 25-14-204(1)(v), (z)", title25,
    "The state smoking prohibition covers indoor public buildings and libraries, subject to statutory exceptions."⟩,
    "smoking tobacco inside a public library", .prohibits,
    ⟨["enclosed public library", "person smoking tobacco"], ["state statutory exception"]⟩⟩
  lower := ⟨⟨"City of Glendale", "Glendale Municipal Code §§ 8.28.010–.020",
    "https://ecode360.com/47869259#47869262", "Smoking is unlawful in all enclosed areas of buildings or facilities controlled by the city."⟩,
    "smoking tobacco inside a public library", .prohibits,
    ⟨["enclosed public library", "person smoking tobacco", "Glendale city control"], []⟩⟩
  scenario := ⟨["enclosed public library", "person smoking tobacco", "Glendale city control"],
    ["state statutory exception"]⟩
  explanation := "Both published rules prohibit smoking tobacco in the stated indoor city-controlled library scenario."

def rtdVehicleSmoking : Comparison where
  id := "rtd-vehicle-smoking"
  title := "Smoking on an RTD passenger bus"
  jurisdictionIds := ["08", "special-64116"]
  period := "2026 C.R.S. and published RTD Code of Conduct"
  higher := ⟨⟨"Colorado", "C.R.S. § 25-14-204(1)(c)", title25,
    "Colorado prohibits smoking in government-owned or operated means of mass transportation, including buses."⟩,
    "smoking tobacco inside a public transit bus", .prohibits,
    ⟨["government-operated passenger bus", "passenger smoking tobacco"], ["state statutory exception"]⟩⟩
  lower := ⟨⟨"Regional Transportation District", "RTD Code of Conduct ¶ 9",
    "https://www.rtd-denver.com/transit-police/code-of-conduct",
    "Rule 9 prohibits smoking or vaping any substance and the use of chewing tobacco on any RTD vehicle or within prohibited areas."⟩,
    "smoking tobacco inside a public transit bus", .prohibits,
    ⟨["government-operated passenger bus", "passenger smoking tobacco", "RTD vehicle"], []⟩⟩
  scenario := ⟨["government-operated passenger bus", "passenger smoking tobacco", "RTD vehicle"],
    ["state statutory exception"]⟩
  explanation := "The district’s passenger-bus rule and the statewide indoor smoking rule impose the same prohibition for the stated tobacco-smoking scenario."

def comparisons : List Comparison :=
  [blackHawk, longmont, fortCollins, northglennHotelSmoking, glendaleBuildingSmoking,
    rtdVehicleSmoking, boulderValley, boulderCounty, boulderCountyWages]

theorem rtd_smoking_compatible : rtdVehicleSmoking.finding = .compatibleInScenario := by decide

theorem northglenn_hotel_regulatory_gap : northglennHotelSmoking.finding = .regulatoryGap := by decide

theorem glendale_smoking_compatible : glendaleBuildingSmoking.finding = .compatibleInScenario := by decide

theorem black_hawk_has_direct_overlap : canDirectlyContradict blackHawk.higher blackHawk.lower = true := by decide

theorem northglenn_exception_is_not_protected_permission :
    canDirectlyContradict northglennHotelSmoking.higher northglennHotelSmoking.lower = false := by decide

theorem boulder_wage_floors_compatible : boulderCountyWages.finding = .compatibleInScenario := by decide

theorem boulder_wage_required_2026 (paidCents : Nat) :
    (coloradoWage2026 ≤ paidCents ∧ boulderCountyWage2026 ≤ paidCents) ↔ 1682 ≤ paidCents := by
  exact wageFloors_equivalent _ _ _

theorem black_hawk_direct_conflict : blackHawk.finding = .directContradiction := by decide

theorem longmont_conflict : longmont.finding = .operationalConflict := by decide
theorem fort_collins_conflict : fortCollins.finding = .operationalConflict := by decide
theorem boulder_valley_compatible : boulderValley.finding = .compatibleInScenario := by decide
theorem boulder_county_compatible : boulderCounty.finding = .compatibleInScenario := by decide

example : assess longmont.higher longmont.lower longmont.scenario none = .needsReview := by decide
example : assess boulderValley.higher boulderValley.lower ⟨[], []⟩ none = .needsReview := by decide
example : assess boulderValley.higher boulderValley.lower
    ⟨boulderValley.scenario.present ++ ["limited classroom demonstration"], []⟩ none = .disjoint := by decide
example : assess {boulderValley.higher with effect := .protectedPermission}
    boulderValley.lower boulderValley.scenario none = .directContradiction := by decide

end ColoradoLaw
