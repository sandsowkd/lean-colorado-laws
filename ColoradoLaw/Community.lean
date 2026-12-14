import ColoradoLaw.Municipal

namespace ColoradoLaw

private def t38 := "https://olls.info/crs/crs2026-title-38.pdf"
private def gvr2020 := "https://www.gvrhoa.com/_files/ugd/35c3df_c2db77bd597947e1a812bf83aa761814.pdf"
private def gvr2021 := "https://www.gvrhoa.com/_files/ugd/35c3df_1650d0cdf7564f96b871dc041a6b6374.pdf"
private def gvr2023 := "https://www.gvrhoa.com/_files/ugd/35c3df_e4875dabc5cc4d4eb5db11aa14b7e2d3.pdf"
private def hrca2025 := "https://hrcaonline.org/Portals/0/Documents/covenants/2025-06_ResidentialmprovementGuidelines.pdf?ver=3ZUlKLMOpiB58cPyCpGDJw%3d%3d"
private def gvrName := "Green Valley Ranch HOA"

def gardenSource : Source := ⟨"Colorado", "C.R.S. § 38-33.3-106.5(1)(i.5)(I)(D), (V)–(VI)", t38,
  "For a detached single-family home, the association may regulate design but may not prohibit vegetable gardens in front, side or back yards. Safety, fire protection and protective structural restrictions are preserved."⟩

private def gardenResolution : Source := ⟨gvrName, "Xeriscaping and Gardens Resolution, part b (August 16, 2023)", gvr2023,
  "The resolution expressly permits vegetable gardens in the front, back and side yards."⟩

private def signResolution : Source := ⟨gvrName, "Flags and Signs Resolution §§ 1.2, 3, 5 (September 7, 2021)",gvr2021,
  "Section 1.2 expressly replaces §§ 3.39, 3.40 and 3.80 of the earlier guidelines. The replacement regulates signs by number, size and location and addresses commercial messages separately."⟩

private def garden (id title period region : String) (source : Source) (banned : Bool)
    (reading : String) : Comparison where
  id := id
  title := title
  period := period
  jurisdictionIds := ["08",region]
  higher := ⟨gardenSource,"front-yard vegetable garden",.protectedPermission,
    ⟨["covered common interest community","detached single-family home","owner’s front yard","vegetable garden"],
      ["bona fide safety restriction","fire buffer or defensible space issue","protective grading, drainage or structural concern"]⟩⟩
  lower := ⟨source,"front-yard vegetable garden",if banned then .prohibits else .exemption,
    ⟨[source.authority,"owner’s front yard","vegetable garden","other applicable design conditions satisfied"],[]⟩⟩
  scenario := ⟨["covered common interest community","detached single-family home","owner’s front yard","vegetable garden",
    source.authority,"other applicable design conditions satisfied"],
    ["bona fide safety restriction","fire buffer or defensible space issue","protective grading, drainage or structural concern"]⟩
  explanation := reading

def gvrGardens := garden "gvr-gardens" "Green Valley Ranch · front-yard gardens"
  "Resolution effective August 16, 2023 · 2026 C.R.S." "08031" gardenResolution false
  "The 2023 resolution allows a detached homeowner’s front-yard vegetable garden on the assumed facts. This newer text addresses the apparent conflict in the 2020 guidelines."

def gvrOldGardens : Comparison := {
  garden "gvr-old-gardens" "Green Valley Ranch · older garden restriction"
    "Earlier wording · 2020 guidelines compared with 2026 law" "08031"
    ⟨gvrName,"Residential Improvement Guidelines § 3.45 (2020)",gvr2020,
     "The 2020 guidelines limit vegetable gardens to the rear or side yard."⟩ true
    "The older placement restriction would conflict if applied today. The same HOA published a resolution effective August 16, 2023 expressly allowing front-yard gardens. This is a version comparison, not evidence of present enforcement." with
    supportingSources := [gardenResolution]
}

def highlandsGardens := garden "highlands-gardens" "Highlands Ranch · front-yard gardens"
  "Guidelines updated June 2025 · 2026 C.R.S." "08035"
  ⟨"Highlands Ranch Community Association","Residential Improvement Guidelines § 2.34",hrca2025,
   "Vegetable gardens are allowed in the front, back and side yards. Architectural approval may be required."⟩ false
  "Both texts accommodate a compliant front-yard vegetable garden. The test assumes all applicable design conditions have been satisfied."

def gvrOldSigns : Comparison where
  id := "gvr-old-signs"
  title := "Green Valley Ranch · superseded political sign deadline"
  period := "Replaced September 7, 2021 · comparison against 2026 law"
  jurisdictionIds := ["08","08031"]
  higher := ⟨⟨"Colorado","C.R.S. § 38-33.3-106.5(1)(c)",t38,
    "The association cannot regulate noncommercial yard or window signs on the basis of their message. Reasonable content-neutral rules are allowed."⟩,
    "one noncommercial election sign 60 days before voting",.protectedPermission,
    ⟨["covered common interest community","owner’s yard","political message","neutral limits satisfied"],["commercial message"]⟩⟩
  lower := ⟨⟨gvrName,"Residential Improvement Guidelines § 3.80(A) (2020)",gvr2020,
    "The earlier political-sign clause disallows display more than 45 days before the election."⟩,
    "one noncommercial election sign 60 days before voting",.prohibits,
    ⟨["political message","60 days before election","apply 2020 text in isolation"],[]⟩⟩
  scenario := ⟨["covered common interest community","owner’s yard","political message","neutral limits satisfied",
    "60 days before election","apply 2020 text in isolation"],["commercial message"]⟩
  explanation := "An election-specific cutoff would clash with the state protection if enforced today. Section 1.2 of the 2021 resolution expressly replaced this section. The comparison does not claim a conflict during a period of concurrent legal effect."
  supportingSources := [signResolution]

def gvrSign : Comparison := {
  gvrOldSigns with
  id := "gvr-sign"
  title := "Green Valley Ranch · replacement sign policy"
  period := "Resolution effective September 7, 2021 · 2026 C.R.S."
  lower := ⟨signResolution,gvrOldSigns.higher.subject,.exemption,
    ⟨["one sign within size and placement limits","replacement resolution"],[]⟩⟩
  scenario := ⟨["covered common interest community","owner’s yard","political message","neutral limits satisfied",
    "60 days before election","one sign within size and placement limits","replacement resolution"],["commercial message"]⟩
  explanation := "The 2021 replacement allows the modeled single noncommercial sign under the stated neutral limits. This test does not adjudicate the reasonableness of every restriction."
  supportingSources := []
}

def gvrCommercialFlag : Comparison where
  id := "gvr-commercial-flag"
  title := "Green Valley Ranch · commercial advertising flag"
  period := "Resolution effective September 7, 2021 · 2026 C.R.S."
  jurisdictionIds := ["08","08031"]
  higher := ⟨⟨"Colorado","C.R.S. § 38-33.3-106.5(1)(a)",t38,
    "The state expressly allows associations to prohibit flags bearing commercial messages."⟩,
    "commercial advertising flag",.exemption,⟨["flag advertising products for sale"],[]⟩⟩
  lower := ⟨⟨gvrName,"Flags and Signs Resolution § 4.4",gvr2021,
    "The resolution prohibits flags with commercial messages or advertisements."⟩,
    "commercial advertising flag",.prohibits,⟨["flag advertising products for sale",gvrName],[]⟩⟩
  scenario := ⟨["flag advertising products for sale",gvrName],[]⟩
  explanation := "A commercial product advertisement falls within the statute’s express exception. This comparison does not cover noncommercial notices."

def highlandsClothesline : Comparison where
  id := "highlands-clothesline"
  title := "Highlands Ranch · screened retractable clothesline"
  period := "Guidelines updated June 2025 · 2026 C.R.S."
  jurisdictionIds := ["08","08035"]
  higher := ⟨⟨"Colorado","C.R.S. § 38-33.3-106.7(1)(b)(V), (2)–(3)",t38,
    "The statute protects qualifying retractable clotheslines against effective prohibition, with exceptions for specified property interests, aesthetics and safety."⟩,
    "use of a retractable clothesline",.protectedPermission,
    ⟨["owner’s private yard","reduces residential fossil energy consumption","retractable line"],
      ["other ownership, lease, commercial lien or common element","applicable safety or aesthetic exception"]⟩⟩
  lower := ⟨⟨"Highlands Ranch Community Association","Residential Improvement Guidelines § 2.18",hrca2025,
    "The guidelines dispense with approval for screened backyard lines that are retracted or removed after use."⟩,
    "use of a retractable clothesline",.exemption,⟨["screened backyard","retracted after each use","retractable line"],[]⟩⟩
  scenario := ⟨["owner’s private yard","reduces residential fossil energy consumption","retractable line",
    "screened backyard","retracted after each use"],["other ownership, lease, commercial lien or common element","applicable safety or aesthetic exception"]⟩
  explanation := "The approval exception accommodates the qualifying line. Independent supplemental declarations are outside this example."

def schoolTobacco (id authority region url : String) : Comparison := {
  boulderValley with
  id := id ++ "-tobacco"
  title := authority ++ " · smoking on school property"
  jurisdictionIds := ["08",region]
  period := "Published policy ADC · 2026 C.R.S."
  lower := ⟨⟨authority,"Policy ADC",url,"The policy forbids students, staff and the public from using tobacco on school property."⟩,
    "tobacco use",.prohibits,⟨["school property", "visitor smoking tobacco",authority],[]⟩⟩
  scenario := ⟨["school property","visitor smoking tobacco",authority],["limited classroom demonstration"]⟩
  explanation := "The visitor ban matches the policy content required by state law in this scenario. The state duty falls on the district board."
}

def denverLibrary : Comparison := {
  glendaleBuildingSmoking with
  id := "denver-library"
  title := "Denver Public Library · indoor tobacco smoking"
  period := "Published library use policy · 2026 C.R.S."
  jurisdictionIds := ["08","08031","place-0820000"]
  lower := ⟨⟨"Denver Public Library","Library Use Policy, Healthy and Clean Environment",
    "https://www.denverlibrary.org/node/176","The library maintains a smoke-free environment."⟩,
    glendaleBuildingSmoking.lower.subject,.prohibits,⟨["Denver Public Library","person smoking tobacco"],[]⟩⟩
  scenario := ⟨["enclosed public library","person smoking tobacco","Denver Public Library"],["state statutory exception"]⟩
  explanation := "Both texts prohibit the modeled indoor smoking."
}

def communityComparisons : List Comparison :=
  [gvrOldGardens,gvrOldSigns,gvrGardens,gvrSign,gvrCommercialFlag,highlandsGardens,highlandsClothesline,
    schoolTobacco "poudre" "Poudre School District" "school-0803990"
      "https://resources.finalsite.net/images/v1782927890/psdschoolsorg9/jjdmmao6ntpq2tywvhc5/ADC.pdf",
    schoolTobacco "stvrain" "St. Vrain Valley School District" "school-0805370"
      "https://www.svvsd.org/wp-content/uploads/2020/08/ADC.pdf",denverLibrary]

theorem old_wording_only : (communityComparisons.take 2).map Comparison.finding =
    [.directContradiction, .directContradiction] := by decide

theorem published_replacements_and_other_policies :
    (communityComparisons.drop 2).map Comparison.finding = List.replicate 8 .compatibleInScenario := by decide

def allComparisons := municipalComparisons ++ communityComparisons ++ comparisons

end ColoradoLaw
