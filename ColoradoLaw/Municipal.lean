import ColoradoLaw.Cases

namespace ColoradoLaw

/- A family-neutral limit must have the same result when only kinship
   changes. Size and all permissible safety and program criteria are fixed. -/
def KinshipNeutral (decision : Nat → Bool → Bool) : Prop :=
  ∀ size, decision size true = decision size false

def familyCap (cap size : Nat) (related : Bool) : Bool :=
  related || decide (size ≤ cap)

theorem familyCap_difference (cap size : Nat) :
    familyCap cap size true ≠ familyCap cap size false ↔ cap < size := by
  simp [familyCap]

theorem familyCap_not_neutral (cap : Nat) : ¬ KinshipNeutral (familyCap cap) :=
  fun neutral => (familyCap_difference cap (cap + 1)).mpr (Nat.lt_succ_self cap)
    (neutral (cap + 1))

def johnstownLimit (variance : Bool) := familyCap (if variance then 5 else 3)

theorem johnstown_counterexample (variance : Bool) :
    johnstownLimit variance 6 true ≠ johnstownLimit variance 6 false := by
  cases variance <;> decide

theorem johnstown_small_household (variance : Bool) :
    johnstownLimit variance 3 true = johnstownLimit variance 3 false := by
  cases variance <;> decide

/-- The roomer count stays at two. In the first group the two resident hosts
    are related. In the second all four residents are unrelated. -/
def wigginsRoomers (hostsUnrelated : Bool) : Bool :=
  decide ((if hostsUnrelated then 2 else 1) + 2 ≤ (3 : Nat))

theorem wiggins_counterexample : wigginsRoomers true ≠ wigginsRoomers false := by decide

private def occupancy (id city region citation url detail facts note : String) : Comparison where
  id := id ++ "-occupancy"
  title := city ++ " and relationship-based occupancy limits"
  period := "Published text · conditional application of the 2026 HOME Act"
  jurisdictionIds := ["08",region]
  higher := ⟨⟨"Colorado", "C.R.S. § 29-20-111(2)–(4)",
    "https://olls.info/crs/crs2026-title-29.pdf",
    "A local government may not limit how many people live in one dwelling on the basis of familial relationship. The statute identifies health and safety standards and affordable-housing program guidelines as permissible bases."⟩,
    "apply a kinship-based limit to this dwelling", .prohibits,
    ⟨["HOME Act governs", "single dwelling", "kinship changes the result"],
      ["demonstrated health or safety basis", "affordable-housing program limit"]⟩⟩
  lower := ⟨⟨city,citation,url,detail⟩, "apply a kinship-based limit to this dwelling", .requires,
    ⟨[city, facts, "local text applied as written"], []⟩⟩
  scenario := ⟨["HOME Act governs", "single dwelling", "kinship changes the result", city,
    facts, "local text applied as written"], ["demonstrated health or safety basis",
    "affordable-housing program limit"]⟩
  explanation := note ++ " This is a test of the cited text. Application of the state statute, home-rule issues and actual enforcement require separate review."

def johnstown := occupancy "johnstown" "Johnstown" "place-0839855"
  "Johnstown Municipal Code § 17-4-3(H)" "https://ecode360.com/49253173#49250504"
  "The published standard limits an unrelated household to three people. The director may approve up to five. Group homes are exempt."
  "six unrelated occupants in an ordinary household outside the group-home exemption"
  "Six unrelated people exceed even the discretionary cap of five. Six siblings pass the kinship test with the same dwelling and headcount. Applying that distinction clashes with the state prohibition."

def wiggins := occupancy "wiggins" "Wiggins" "place-0884770"
  "Wiggins Code § 153.058(A)"
  "https://codelibrary.amlegal.com/codes/wigginsco/latest/wiggins_co/0-0-0-4728"
  "For an accessory rental of rooms, the published condition limits the total number of unrelated occupants, including roomers, to three."
  "two unrelated hosts and two unrelated roomers, all other accessory-rental conditions met"
  "Four unrelated people exceed three. With two related hosts and the same two independent roomers, there are at most three mutually unrelated occupants. This reads the condition as an occupancy limit and counts the related hosts as one group."

def northglennKinship : Comparison := {
  occupancy "northglenn" "Northglenn" "place-0854330"
    "Northglenn Municipal Code § 11-7-7(a)(4)–(7), (b)" "https://ecode360.com/51705100#51705579"
    "The city expressly claims local priority over the HOME Act for its household definition. The definition limits an unrelated group to two per bedroom plus two."
    "seven unrelated residents in a two-bedroom dwelling where the city applies its family definition as an occupancy limit"
    "The modeled cap is six for unrelated occupants. The city expressly disputes state priority. The result is conditional on state law governing and this definition being applied to limit occupancy." with
  supportingSources := [⟨"Northglenn", "Northglenn Municipal Code § 11-7-6, Family",
    "https://ecode360.com/51705100#51705450", "The definition uses separate alternatives for related and unrelated occupants."⟩]
}

example : familyCap (2 * 2 + 2) 7 true ≠ familyCap (2 * 2 + 2) 7 false := by decide

structure SmokingCode where
  id : String
  city : String
  region : String
  sectionNo : String
  url : String
  hotel : String
  office : String

private def haxtunCode : SmokingCode :=
  ⟨"haxtun","Haxtun","place-0834960","§ 93.04",
  "https://codelibrary.amlegal.com/codes/haxtunco/latest/haxtun_co/0-0-0-1877","(C)","(G)"⟩
private def winterParkCode : SmokingCode :=
  ⟨"winter-park","Winter Park","place-0885705","§ 4-11-4",
  "https://codelibrary.amlegal.com/codes/winterparkco/latest/winterpark_co/0-0-0-2017","(A)(3)","(A)(6)"⟩
private def vailCode : SmokingCode :=
  ⟨"vail","Vail","place-0880040","§ 5-4-3",
  "https://codelibrary.amlegal.com/codes/vailco/latest/vail_co/0-0-0-3448","(A)(4)","(A)(6)"⟩
private def northglennCode : SmokingCode :=
  ⟨"northglenn","Northglenn","place-0854330","§ 9-14-5",
  "https://ecode360.com/51681925#51682010","(1)(c)","(1)(g)"⟩

private def smokingException (code : SmokingCode)
    (key action cite stateReading localRef localReading : String) (facts : List String) : Comparison where
  id := code.id ++ "-" ++ key ++ "-smoking"
  title := code.city ++ " · " ++ action
  jurisdictionIds := ["08",code.region]
  period := "Published code compared with 2026 C.R.S."
  higher := ⟨⟨"Colorado", "C.R.S. §§ 25-14-204(1)" ++ cite ++ ", 25-14-205",
    "https://olls.info/crs/crs2026-title-25.pdf", stateReading⟩,
    action, .prohibits, ⟨["indoor tobacco smoking", action], ["state statutory exception"]⟩⟩
  lower := ⟨⟨code.city, code.sectionNo ++ localRef, code.url, localReading⟩,
    action, .exemption, ⟨code.city :: action :: facts,[]⟩⟩
  scenario := ⟨["indoor tobacco smoking", action, code.city] ++ facts,["state statutory exception"]⟩
  minimumStringency := northglennHotelSmoking.minimumStringency
  explanation := "The cited local language is less restrictive for this scenario. State law still prohibits smoking here. The model treats local permission as relief from the municipal ban only. The test does not determine the validity of an older ordinance."

def hotelGap (code : SmokingCode) := smokingException code "hotel" "Smoking in a rented hotel room" "(dd)"
  "The state ban expressly includes hotel and motel rooms. The former hotel exception was repealed."
  code.hotel "The local text allows an exception for rented hotel or motel rooms within a 25% limit."
  ["one designated smoking room in a fully occupied four-room hotel", "rented to an adult guest"]

def workplaceGap (code : SmokingCode) := smokingException code "office" "Smoking in a small private workplace" "(k)(I)"
  "The indoor smoking ban covers nonexempt workplaces regardless of employee count or public access."
  code.office "The published clause excepts a workplace closed to the public under the control of an employer with at most three employees."
  ["ordinary enclosed office", "closed to the public", "employer has exactly three employees and controls the premises"]

def vailStage := smokingException vailCode "stage" "Smoking on an indoor theater stage" "(x)"
  "The statewide restriction covers theaters." "(A)(7)"
  "Vail lists performers smoking as part of a theater stage production."
  ["performer smoking actual tobacco in a stage production", "indoor theater"]

def vailAssisted := smokingException vailCode "assisted" "Smoking in an assisted living facility" "(ee)"
  "The statewide restriction covers assisted living facilities." "(A)(8)"
  "The local text lists enclosed, ventilated smoking areas restricted to residents and their guests."
  ["shared indoor smoking lounge outside private quarters", "designated and separately ventilated",
   "assisted living facility", "access limited to residents and guests"]

def municipalComparisons : List Comparison :=
  [johnstown, wiggins, northglennKinship, hotelGap haxtunCode, hotelGap winterParkCode, hotelGap vailCode,
   workplaceGap northglennCode, workplaceGap haxtunCode, workplaceGap winterParkCode, workplaceGap vailCode,
   vailStage, vailAssisted]

theorem occupancy_conflicts :
    [johnstown, wiggins, northglennKinship].map Comparison.finding = List.replicate 3 .directContradiction := by decide

theorem smoking_gaps : (municipalComparisons.drop 3).map Comparison.finding =
    List.replicate 9 .regulatoryGap := by decide

theorem smoking_gap_is_not_direct (c : Comparison) (h : c.hasRegulatoryGap = true) :
    canDirectlyContradict c.higher c.lower = false := by
  obtain ⟨_,_,h₁,h₂,_,_⟩ := c.hasRegulatoryGap_iff.mp h
  simp [canDirectlyContradict, h₁,h₂,directClash]

end ColoradoLaw
