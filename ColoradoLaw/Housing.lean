import ColoradoLaw.Review

namespace ColoradoLaw.Housing

/- 29-35-402(9), (21) and 29-35-403. Inputs are factual determinations;
   a municipality's name or a county boundary alone does not prove coverage. -/
inductive Location where
  | municipality (statePopulation : Nat)
  | countyPortion (decennialPopulationOfCDP : Option Nat)
  deriving Repr

def subject (loc : Location) (inMetropolitanPlanningOrganization : Bool) : Bool :=
  inMetropolitanPlanningOrganization &&
  match loc with
  | .municipality n => decide (1000 ≤ n)
  | .countyPortion (some n) => decide (40000 ≤ n)
  | .countyPortion none => false

structure Parcel where
  waterAndSewage : Bool
  insufficientWellPermit : Bool
  historic : Bool
  inHistoricDistrict : Bool
  floodway : Bool
  hundredYearFloodplain : Bool

def exempt (p : Parcel) : Bool :=
  !p.waterAndSewage || p.insufficientWellPermit || (p.historic && !p.inHistoricDistrict) ||
  p.floodway || p.hundredYearFloodplain

def covered (date : Nat) (loc : Location) (mpo : Bool) (p : Parcel) :=
  decide (date ≥ 20250630) && subject loc mpo && !exempt p

theorem county_coverage (date population : Nat) (mpo : Bool) (p : Parcel) :
    covered date (.countyPortion (some population)) mpo p = true ↔
    20250630 ≤ date ∧ mpo = true ∧ 40000 ≤ population ∧ exempt p = false := by
  simp [covered, subject, and_assoc]

theorem municipal_coverage (date population : Nat) (mpo : Bool) (p : Parcel) :
    covered date (.municipality population) mpo p = true ↔
    20250630 ≤ date ∧ mpo = true ∧ 1000 ≤ population ∧ exempt p = false := by
  simp [covered,subject,and_assoc]

example : subject (.countyPortion (some 39999)) true = false ∧
    subject (.municipality 1000) true = true ∧ subject (.countyPortion none) true = false := by decide

inductive ProofRequest where
  | continuing
  | newUnit (simultaneousPrimary : Bool)
  | shortTermLicense
  deriving Repr

/-- Only tests the stated residency exceptions, not the applicant’s entitlement. -/
def residencyException : ProofRequest → Bool
  | .continuing => false
  | .newUnit simultaneous => !simultaneous
  | .shortTermLicense => true

theorem simultaneous_only (simultaneous : Bool) :
    residencyException (.newUnit simultaneous) = false ↔ simultaneous = true := by
  cases simultaneous <;> decide

def newSpaceException (existing zoningOnJan1_2024 streetBan : Bool) : Bool :=
  !existing && zoningOnJan1_2024 && streetBan

def johnstownSpace (existing streetBan : Bool) := !existing && streetBan

theorem parking_difference (existing zoning streetBan : Bool) :
    (johnstownSpace existing streetBan && !newSpaceException existing zoning streetBan) = true ↔
      existing = false ∧ streetBan = true ∧ zoning = false := by
  cases existing <;> cases streetBan <;> cases zoning <;> decide

/-- C.R.S. § 29-35-402(18) covers the 500 to 750 square-foot range.
    § 403(3)(c) reserves the ability to cap size at the principal dwelling. -/
def johnstownSize (primary area : Nat) (largeLot : Bool) :=
  decide (500 ≤ area ∧ area ≤ (if largeLot then 1000 else 750) ∧ area ≤ primary)

theorem size_window (primary area : Nat) (big : Bool)
    (lo : 500 ≤ area) (hi : area ≤ 750) :
    johnstownSize primary area big = true ↔ area ≤ primary := by
  cases big <;> simp [johnstownSize, lo, hi] <;> omega

/-- § 38-33.3-106.5(6) uses recording for declarations and adoption or
    amendment for rules and bylaws. No inference follows about (4) or (5). -/
def recentRestriction (recordedOrAdoptedOrAmended : Nat) (presentMay30 zoningAllows : Bool) :=
  decide (20240701 ≤ recordedOrAdoptedOrAmended) && !presentMay30 && zoningAllows

def centerRule (adoption : Nat) (inCenter moreRestrictive : Bool) :=
  (decide (adoption < 20240513) && inCenter && moreRestrictive) ||
  (decide (20240513 ≤ adoption) && inCenter && moreRestrictive)

theorem both_center_periods (day : Nat) (inCenter restrictive : Bool) :
    centerRule day inCenter restrictive = true ↔ inCenter = true ∧ restrictive = true := by
  by_cases h : day < 20240513
  · simp [centerRule,h,show ¬ 20240513 ≤ day by omega]
  · simp [centerRule,h,show 20240513 ≤ day by omega]

example : recentRestriction 20240701 false true = true ∧
    recentRestriction 20240630 false true = false ∧
    recentRestriction 20240701 true true = false := by decide

private def t29 := "https://olls.info/crs/crs2026-title-29.pdf"
private def jUrl := "https://ecode360.com/49253173#49250625"
private def nUrl := "https://ecode360.com/51702313#51702765"
private def scopeSource : Source := ⟨"Colorado","C.R.S. §§ 29-35-402(2), (9), (21) and 29-35-403(4)",t29,
  "A covered municipality must meet the population and metropolitan planning tests. Water and sewer service, well permits, certain historic properties and mapped flood areas affect parcel coverage."⟩
private def nPriority : Source := ⟨"Northglenn","City Code § 11-3-4(d)(1)(D)",nUrl,
  "The city expressly claims home-rule priority over House Bill 24-1152 for accessory dwelling units."⟩
private def residence : Source := ⟨"Colorado","C.R.S. § 29-35-403(2)(b)",t29,
  "Owner occupancy cannot be required. Proof of residency can be required when applying to construct or convert a unit, except for simultaneous construction with a new primary dwelling. A separate exception covers a short-term rental license or permit."⟩
private def jFiling : Source := ⟨"Johnstown","Town Code § 17-4-4(B)(2)(b)",jUrl,
  "The applicant must provide proof of owner residency when filing the application."⟩
private def housing (id region title subject : String) (higher lower : Source) (facts : List String)
    (forbidden : Bool) (detail : String) (extra : List Source := []) : Comparison :=
  let common := ["2026 application or continuing requirement","state rule controls","subject jurisdiction",
    "nonexempt parcel","qualifying accessory dwelling unit at a detached single-unit home",
    "local rule applied literally","no short-term rental"] ++ facts
  { id := "adu-" ++ id
    title := title
    period := "Conditional application of Colorado ADU law · from June 30, 2025"
    jurisdictionIds := ["08",region]
    higher := ⟨higher,subject,if forbidden then .prohibits else .exemption,⟨common,[]⟩⟩
    lower := ⟨lower,subject,.requires,⟨lower.authority :: facts,[]⟩⟩
    scenario := ⟨lower.authority :: common,[]⟩
    explanation := detail
    supportingSources := scopeSource :: extra }

def northglennResidence := housing "northglenn" "place-0854330" "Northglenn · continued owner occupancy"
  "require the owner to live in one of the two units" residence
  ⟨"Northglenn","City Code § 11-3-4(d)(2)(B)(i)",nUrl,
    "The owner must reside in the primary dwelling or in the accessory dwelling unit."⟩
  ["units already built","owner moves away","both dwellings rented long-term"] (!residencyException .continuing)
  "An ongoing residential requirement goes beyond proof at the time of application. The city explicitly disputes state priority. This comparison assumes the state provision controls and the city enforces continued residence." [nPriority]

def johnstownSimultaneous := housing "joint" "place-0839855" "Johnstown · building both homes at once"
  "demand proof of current owner residency at filing" residence jFiling
  ["new primary home and accessory unit built simultaneously","owner cannot yet live on the parcel"]
  (!residencyException (.newUnit true))
  "The town’s filing clause states no simultaneous-construction exception. Requiring existing residency for this joint project would conflict if the state exception applies. Confirm the town’s application procedure."

def johnstownExisting := housing "existing" "place-0839855" "Johnstown · adding to an existing home"
  "demand proof of current owner residency at filing" residence jFiling
  ["primary home already built","application to add an accessory unit"]
  (!residencyException (.newUnit false))
  "The state expressly permits the residency check for this application. The exception does not establish a continuing residency duty."

private def stateParking : Source := ⟨"Colorado","C.R.S. § 29-35-403(2)(a), (3)(a)–(b)",t29,
  "A new space requires no usable existing space, a zone requiring at least one space for the primary unit on January 1, 2024, and a block where street parking is prohibited."⟩
private def jParking : Source := ⟨"Johnstown","Town Code § 17-4-4(B)(3)(f)",jUrl,
  "The text requires a new space if there is no existing off-street parking and on-street parking is prohibited."⟩

def parkingYes := housing "space" "place-0839855" "Johnstown · new parking space in a qualifying zone"
  "require one new parking space" stateParking jParking
  ["no existing space","street parking banned","primary parking requirement on January 1, 2024"]
  (!newSpaceException false true true)
  "All three state conditions are met here. A requirement for one new space fits the exception."

def parkingUnknown : Comparison := {
  parkingYes with
  id := "adu-parking-question"
  title := "Johnstown · historical zoning requirement unknown"
  higher := ⟨stateParking,"require one new parking space",.prohibits,
    ⟨["state governs this parcel","no existing space","street parking banned"],["primary parking requirement on January 1, 2024"]⟩⟩
  lower := ⟨jParking,"require one new parking space",.requires,⟨["no existing space","street parking banned"],[]⟩⟩
  scenario := ⟨["state governs this parcel","no existing space","street parking banned"],[]⟩
  explanation := "The state exception has a third condition. The actual January 2024 zoning requirement must be established. Without it, the outcome remains open. No affected parcel is assumed to exist." }

private def sizeSource : Source := ⟨"Colorado","C.R.S. §§ 29-35-402(18)(b), 29-35-403(2)(c), (3)(c)",t29,
  "The ordinary protected size range is 500 to 750 square feet. The local government may cap the unit at the size of the primary home."⟩

def johnstownArea := housing "area" "place-0839855" "Johnstown · 750-square-foot accessory unit"
  "permit the specified floor area under the size rule" sizeSource
  ⟨"Johnstown","Town Code § 17-4-4(B)(3)(b)",jUrl,
    "On a lot at most 1.5 acres, the unit must be between 500 and 750 square feet and no larger than the main dwelling."⟩
  ["one-acre lot","1,200-square-foot primary","750-square-foot accessory unit"]
  (!johnstownSize 1200 750 false)
  "A 750-square-foot unit is on the upper boundary of the town’s range. Other permit requirements remain separate."

def douglas : Comparison where
  id := "adu-douglas"
  title := "Douglas County · second accessory dwelling unit"
  period := "County code dated June 24, 2025 · state law in 2026"
  jurisdictionIds := ["08","08035"]
  higher := ⟨⟨"Colorado","C.R.S. § 29-35-403(1), (3)(d)",t29,
    "The one-unit allowance does not prevent a local government from allowing multiple accessory units."⟩,
    "consider allowing a second accessory dwelling",.exemption,⟨["second unit proposed"],[]⟩⟩
  lower := ⟨⟨"Douglas County","Land Use Code § 1-325","https://ecode360.com/48762571#48762764",
    "A second unit may be allowed on at least 35 acres if one was already approved or built, subject to review."⟩,
    "consider allowing a second accessory dwelling",.exemption,
    ⟨["second unit proposed","one unit already approved","35-acre parcel"],[]⟩⟩
  scenario := ⟨["second unit proposed","one unit already approved","35-acre parcel"],[]⟩
  explanation := "A county may allow additional units. The 35-acre test is for a second unit, and the local review process does not guarantee approval."

def woodmoor : Comparison where
  id := "adu-woodmoor"
  title := "Woodmoor · older duplex restriction"
  period := "Design manual effective March 22, 2023 · date test only"
  jurisdictionIds := ["08","08041"]
  higher := ⟨⟨"Colorado","C.R.S. § 38-33.3-106.5(6)","https://olls.info/crs/crs2026-title-38.pdf",
    "The restriction on new HOA barriers to zoning-allowed middle housing depends on recording, adoption or amendment from July 1, 2024 and the May 30, 2024 grandfather clause."⟩,
    "prohibit a duplex",.prohibits,⟨["applicable zoning permits a duplex","new restriction from July 1, 2024"],["restriction present May 30, 2024"]⟩⟩
  lower := ⟨⟨"Woodmoor Improvement Association","Project Design Standards Manual, VIII. Building Elements",
    "https://woodmoor.org/download/60/governing-documents/15079/wia-project-design-standards-manual-pdsm.pdf",
    "The 2023 manual states that only one single-family dwelling may be built on a lot and excludes duplexes."⟩,
    "prohibit a duplex",.requires,⟨["2023 manual unchanged"],[]⟩⟩
  scenario := ⟨["2023 manual unchanged","restriction present May 30, 2024"],["new restriction from July 1, 2024"]⟩
  explanation := "The modeled 2023 language falls outside this particular new-restriction test. No conclusion is drawn about local zoning, later amendments, transit-center restrictions or enforceability."

def checks := [northglennResidence,johnstownSimultaneous,johnstownExisting,parkingYes,
               parkingUnknown,johnstownArea,douglas,woodmoor]

theorem findings : checks.map Comparison.finding =
    [.directContradiction,.directContradiction,.compatibleInScenario,.compatibleInScenario,
     .needsReview,.compatibleInScenario,.compatibleInScenario,.disjoint] := by decide

end ColoradoLaw.Housing
