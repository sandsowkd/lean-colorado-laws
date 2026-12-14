import ColoradoLaw.Holdings
import ColoradoLaw.HOA

namespace ColoradoLaw

private def rain (id region authority edition reference url reading : String) : Comparison :=
  let premises := ["covered common interest community", "two qualifying barrels totaling 110 gallons",
     "privately owned detached house", "downspout collection for outdoor watering on the same lot",
     "screened rear-yard location", "architectural approval granted"]
  { id := id ++ "-rain"
    title := authority ++ " · two rain barrels"
    period := edition ++ " · 2026 C.R.S."
    jurisdictionIds := ["08",region]
    higher := ⟨⟨"Colorado","C.R.S. § 38-33.3-106.5(1)(j)","https://olls.info/crs/crs2026-title-38.pdf",
      "An association cannot prohibit qualifying rooftop collection but may impose reasonable appearance and placement rules. The specified property exclusions are assumed absent."⟩,
      "use of two rain barrels",.protectedPermission,
      ⟨premises,["state engineer curtailment","lease, attached unit, common element or association maintenance"]⟩⟩
    lower := ⟨⟨authority,reference,url,reading⟩,"use of two rain barrels",.exemption,
      ⟨authority :: premises,[]⟩⟩
    scenario := ⟨authority :: premises,["state engineer curtailment","lease, attached unit, common element or association maintenance"]⟩
    supportingSources := [⟨"Colorado","C.R.S. § 37-96.5-103","https://olls.info/crs/crs2026-title-37.pdf",
      "The statute caps the count at two and combined capacity at 110 gallons. It restricts building type, location and use."⟩]
    explanation := "The count and total capacity lie exactly at the statutory limits. Both readings allow the approved installation in this example. This does not resolve whether a particular denial or aesthetic condition is reasonable." }

def highlandsRain := rain "highlands" "08035" "Highlands Ranch Community Association"
  "Guidelines updated June 2025" "Residential Improvement Guidelines § 3.11"
  "https://hrcaonline.org/Portals/0/Documents/covenants/2025-06_ResidentialmprovementGuidelines.pdf?ver=3ZUlKLMOpiB58cPyCpGDJw%3d%3d"
  "The guidelines allow up to two rain barrels per dwelling and 110 gallons combined, with approval and placement rules."

def gvrRain := rain "gvr" "08031" "Green Valley Ranch HOA"
  "Guidelines updated June 2020" "Residential Improvement Guidelines § 3.85"
  "https://www.gvrhoa.com/_files/ugd/35c3df_c2db77bd597947e1a812bf83aa761814.pdf"
  "The guidelines require architectural approval and compliance with government rules. They recommend screening and side or rear placement."

def highlandsCapacity (barrels gallons : Nat) : Bool := decide (barrels ≤ 2 ∧ gallons ≤ 110)

theorem highlands_matches_state_capacity (count gallons units : Nat) (hc : 0 < count)
    (hu : 1 ≤ units) (hu' : units ≤ 4) :
    highlandsCapacity count gallons = HOA.rooftopLimits count gallons units := by
  simp [highlandsCapacity,HOA.rooftopLimits,show 1 ≤ count from hc,hu,hu']

theorem two_barrels_compatible :
    [highlandsRain,gvrRain].map Comparison.finding =
      [.compatibleInScenario,.compatibleInScenario] := by decide

private def pineryDocument (filing file sectionNo : String) : Source :=
  ⟨"The Pinery", "Filing " ++ filing ++ ", covenant " ++ sectionNo,
  "https://www.pinery.org/sites/default/files/media/documents/pinery-filing-" ++ file ++ ".pdf",
  "The posted text lists an exception for a professional sign up to one square foot and a sale or rental sign up to five square feet, plus a builder exception."⟩

def signFilings : List Source := [
  pineryDocument "1" "1" "8", pineryDocument "2B" "2b" "8", pineryDocument "3D" "3d" "8",
  pineryDocument "6A" "6a" "7", pineryDocument "7" "7" "7", pineryDocument "1C" "1c" "8",
  pineryDocument "3A/B" "3a-b" "8", pineryDocument "4A" "4a" "8", pineryDocument "8" "8" "7",
  pineryDocument "2" "2" "8", pineryDocument "5A" "5a" "8", pineryDocument "2A" "2a" "8",
  pineryDocument "3C" "3c" "8", pineryDocument "6" "6" "7"]

def pinery : Comparison where
  id := "pinery-sign"
  title := "The Pinery · sign exceptions in 14 covenant filings"
  period := "Earlier recorded language · applicability unresolved"
  jurisdictionIds := ["08","08035"]
  higher := ⟨⟨"Colorado","C.R.S. § 38-33.3-106.5(1)(c)","https://olls.info/crs/crs2026-title-38.pdf",
    "A covered association cannot restrict a noncommercial yard or window sign by its message. Reasonable content-neutral rules may apply."⟩,
    "two-square-foot community message sign",.protectedPermission,
    ⟨["covered association","owner’s yard","denial solely due to message"],["commercial message","valid neutral restriction"]⟩⟩
  lower := ⟨signFilings.head (by simp [signFilings]),"two-square-foot community message sign",.prohibits,
    ⟨["owner’s yard","two-square-foot sign","recorded sign clause still governs this lot"],["builder or sale exception"]⟩⟩
  scenario := ⟨["owner’s yard","two-square-foot sign"],["commercial message","builder or sale exception"]⟩
  explanation := "The text distinguishes professional and sale or rental signs by size. Coverage, the applicable filing, amendments, the reason for denial and the validity of any neutral size limit remain unknown. The fourteen filings are alternatives for different properties. The model leaves the result open."
  supportingSources := signFilings.drop 1 ++ [⟨"Pinery Homeowners’ Association","Covenant directory",
    "https://www.pinery.org/arc-covenants","The association cautions that the posted copies are informational and directs readers to their specific filings and architectural standards."⟩]

theorem pinery_open : pinery.finding = .needsReview := by decide

theorem pinery_conditional : assess pinery.higher pinery.lower
    (jointScenario pinery.higher.scope pinery.lower.scope) none = .directContradiction := by decide

def fullRegister := register ++ [highlandsRain,gvrRain,pinery]

end ColoradoLaw
