import ColoradoLaw.Overlap

namespace ColoradoLaw.HOA

/-- Threshold rules use exact integer cents and whole days. -/
def fenceLimits (baseCost proposedCost days : Nat) : Bool :=
  decide (10 * proposedCost ≤ 11 * baseCost ∧ days ≤ 60)

theorem fenceLimits_iff (base cost days : Nat) :
    fenceLimits base cost days = true ↔ cost ≤ (11 * base) / 10 ∧ days ≤ 60 := by
  simp [fenceLimits]; omega

def rooftopLimits (count gallons units : Nat) : Bool :=
  decide (1 ≤ count ∧ count ≤ 2 ∧ gallons ≤ 110 ∧ 1 ≤ units ∧ units ≤ 4)

theorem rooftopLimits_iff (count gallons units : Nat) :
    rooftopLimits count gallons units = true ↔
    count ∈ [1,2] ∧ gallons ≤ 110 ∧ units ∈ [1,2,3,4] := by
  simp [rooftopLimits]; omega

theorem doorArea (area : Nat) : decide (area > 36) = false ↔ area ≤ 36 := by simp
theorem emergencyWeight (pounds : Nat) : decide (pounds ≤ 10000) = true ↔ pounds < 10001 := by
  simp; omega

example : fenceLimits 10000 11000 60 = true := by decide
example : fenceLimits 10000 11001 60 = false := by decide
example : fenceLimits 10000 10999 61 = false := by decide
example : rooftopLimits 2 110 4 = true := by decide
example : rooftopLimits 2 111 4 = false := by decide
example : rooftopLimits 3 90 1 = false := by decide

/-- Each test covers one narrow action, in a community to which the section
    applies. Failing the test never establishes an unrestricted power to ban. -/
structure Protection where
  title : String
  citation : String
  consequence : String
  scope : Scope

def protections : List Protection := [
  ⟨"Noncommercial yard or window sign", "38-33.3-106.5(1)(c)",
   "The association cannot prohibit the sign or regulate its message in this scenario.",
   ⟨["An owner or occupant displays a sign within the unit boundary or in its window.",
     "The sign complies with reasonable, content-neutral regulations."],
    ["The sign bears a commercial message."]⟩⟩,
  ⟨"Flag on the owner’s property", "38-33.3-106.5(1)(a)",
   "The association cannot prohibit the display or regulate its message in this scenario.",
   ⟨["The flag is on the owner’s property, in a unit window or on an adjoining balcony.",
     "Reasonable content-neutral rules on number, location and size are met."],
    ["The flag bears a commercial message."]⟩⟩,
  ⟨"Religious item on an entry door", "38-33.3-106.5(1)(c.5)",
   "The item is protected against prohibition on the modeled facts.",
   ⟨["The item is on a unit entry door or door frame because of a sincerely held religious belief.",
     "All religious items together cover at most 36 square inches."],
    ["The item threatens safety or health or obstructs the door.",
     "The display is obscene, otherwise illegal or violates a municipal ordinance.",
     "Temporary removal is required for association door work with individual notice."]⟩⟩,
  ⟨"Required emergency vehicle parking", "38-33.3-106.5(1)(d)",
   "The association cannot ban this parking arrangement.",
   ⟨["An occupant parks on a community street, driveway or guest area.",
     "The occupant is an eligible volunteer firefighter or employee of a listed primary emergency provider.",
     "The vehicle must be available at home at designated times as a condition of employment.",
     "Its gross vehicle weight rating is at most 10,000 pounds and the service is visibly identified."],
    ["Parking obstructs emergency access or reasonable use by others."]⟩⟩,
  ⟨"Use of a public right-of-way", "38-33.3-106.5(1)(d.5)",
   "An association cannot prohibit the modeled public use or dictate how the public right-of-way must be used.",
   ⟨["The location is a public right-of-way.",
     "The use follows the applicable local government ordinance, rule or other listed instrument."],[]⟩⟩,
  ⟨"Defensible space for wildfire protection", "38-33.3-106.5(1)(e)",
   "The association cannot prohibit the specified vegetation removal.",
   ⟨["An owner removes vegetation near the dwelling for fire mitigation.",
     "An authorized source prepared the written property plan and it was registered with the association before work.",
     "Removal follows the plan including valid changes and goes no further than necessary.",
     "Applicable standards for slash, stumps, revegetation and contractors are met."],[]⟩⟩,
  ⟨"Disability-related modification", "38-33.3-106.5(1)(g)",
   "The association may not prohibit this qualifying modification.",
   ⟨["The modification concerns a unit or common element.",
     "It is reasonable and necessary for full use and enjoyment by a person with disabilities.",
     "The modification qualifies under 42 U.S.C. § 3604(f)(3)(A)."],[]⟩⟩,
  ⟨"Vegetable garden at a detached house", "38-33.3-106.5(1)(i.5)(I)(D), (V)–(VI)",
   "The association cannot prohibit this garden based on its front, side or back yard location.",
   ⟨["The unit is a detached single-family home outside a condominium.",
     "The garden is a qualifying plot or elevated bed in the owner’s front, back or side yard.",
     "Applicable lawful design requirements are satisfied."],
    ["A bona fide safety rule, fire buffer, defensible space, protective grading or drainage restriction applies."]⟩⟩,
  ⟨"Backyard artificial turf at a detached house", "38-33.3-106.5(1)(i.5)(I)(A), (V)–(VI)",
   "A blanket prohibition on nonvegetative turf grass in this backyard is barred.",
   ⟨["The unit is a detached single-family home outside a condominium.",
     "Nonvegetative turf grass is intended for the owner's backyard.",
     "Other lawful design rules are met."],
    ["A listed safety, fire, drainage or structural protection applies."]⟩⟩,
  ⟨"Rooftop rain barrels", "38-33.3-106.5(1)(j) and 37-96.5-103",
   "The association cannot prohibit this collection. Reasonable appearance and placement rules remain available.",
   ⟨["One or two qualifying barrels have a combined capacity of at most 110 gallons.",
     "The roof serves a primarily residential single-family building or residential building of up to four units.",
     "Use is outdoors on the collection property, with no drinking or household use.",
     "Required permissions from any lessor and attached-unit owners are in place."],
    ["A common element or association-maintained property is used.",
     "The state engineer has curtailed usage."]⟩⟩,
  ⟨"Licensed family child care", "38-33.3-106.5(1)(k)",
   "The operation itself cannot be banned. Ordinary nonbusiness-specific rules, insurance and fencing provisions remain relevant.",
   ⟨["A qualifying family child care home has the required Colorado license.",
     "Applicable lawful insurance, parking, landscaping, architectural and similar conditions are met."],
    ["The community qualifies under the federal Housing for Older Persons Act."]⟩⟩,
  ⟨"Home-based business", "38-33.3-106.5(1)(l)",
   "The association cannot prohibit this business as such.",
   ⟨["The unit is the main office or primary location of the business operations.",
     "The operator is the owner or a resident with the owner’s permission.",
     "Reasonable and applicable association rules and local noise and nuisance requirements are met."],[]⟩⟩,
  ⟨"Mandatory flammable roofing", "38-33.3-106.5(2)",
   "The association may not require this roofing material.",
   ⟨["An association requires cedar shakes or another flammable roofing material."],[]⟩⟩,
  ⟨"Fire-hardened materials", "38-33.3-106.5(3)",
   "The association cannot prohibit the qualifying installation, use or maintenance.",
   ⟨["The action occurs on or after March 12, 2024.",
     "The material meets the statutory definition and will be on the owner’s property."],
    ["A reasonable fencing design restriction applies within the 10% cost and 60-day review limits."]⟩⟩,
  ⟨"Retractable clothesline or heat pump", "38-33.3-106.7(1)–(3)",
   "The association cannot effectively prohibit this qualifying energy-efficiency measure.",
   ⟨["A retractable clothesline or qualifying heat pump reduces fossil energy consumed on the property.",
     "The property belongs to the owner and all necessary lessor or commercial secured-party permissions exist."],
    ["A common element is involved.",
     "A reasonable aesthetic provision or a bona fide safety requirement within subsection (2) governs."]⟩⟩,
  ⟨"Electric vehicle parking", "38-33.3-106.8(2)(c), (3), (3.5), (8)",
   "The association cannot restrict parking on the sole ground that the vehicle is a plug-in vehicle.",
   ⟨["The unit is residential and the vehicle is plug-in electric or plug-in hybrid.",
     "The restriction is based solely on the vehicle being plug-in."],
    ["The unit is a time share or a statutory exception applies."]⟩⟩,
  ⟨"Charging equipment inside a unit", "38-33.3-106.8(2)(a), (3), (3.5), (7)–(8)",
   "The owner’s use or installation is protected in this modeled residential unit.",
   ⟨["The owner installs a qualifying level 1 or 2 charging system at personal expense for personal use inside a residential unit.",
     "The system meets certification and electrical code requirements."],
    ["The unit is a time share.",
     "A listed safety, registration or reasonable aesthetic exception controls."]⟩⟩,
  ⟨"Daily covenant fines", "38-33.3-209.5(1.7)(b)(I)(B)",
   "The association may not impose the fine daily against the unit owner.",
   ⟨["The charge is a fine against a unit owner for a violation of a governing document.",
     "The association is imposing the fine on a daily basis."],[]⟩⟩,
  ⟨"Daily late fees", "38-33.3-209.5(1.7)(b)(I)(A)",
   "The association may not impose late fees daily against the unit owner.",
   ⟨["The association charges a late fee against a unit owner.",
     "It imposes this fee on a daily basis."],[]⟩⟩,
  ⟨"Fines over $500 for one violation", "38-33.3-209.5(1.7)(b)(III)(A)",
   "The total fines exceed the statutory limit for the modeled violation.",
   ⟨["The association has assessed fines against the owner for a governing-document violation.",
     "The total for that single violation exceeds $500."],
    ["The violation threatens public health or safety."]⟩⟩,
  ⟨"Time to cure before legal action", "38-33.3-209.5(1.7)(b)(III)(B)",
   "The association must grant two consecutive thirty-day cure periods before taking legal action for this violation.",
   ⟨["The association seeks legal action against the owner for a violation of its governing documents.",
     "The owner has not been granted two consecutive thirty-day periods to cure."],
    ["The violation threatens public health or safety."]⟩⟩,
  ⟨"Notice and cure for a safety violation", "38-33.3-209.5(1.7)(b)(II)",
   "The association must allow the 72-hour cure period before imposing this fine. The statutory inspection requirement also applies.",
   ⟨["The association reasonably determines a violation threatens public safety or health.",
     "The unit owner received the required written notice.",
     "The proposed fine is for failure to cure before 72 hours have elapsed since receipt."],[]⟩⟩,
  ⟨"Visual proof of cure", "38-33.3-209.5(1.7)(b)(IV)",
   "The statutory cure date is the day the owner sends notice with visual evidence of the cure.",
   ⟨["The unit owner cured the violation within the allowed period.",
     "The owner sent the association a cure notice accompanied by visual evidence of that cure."],[]⟩⟩,
  ⟨"Referral to a collection agency or attorney", "38-33.3-209.5(1.7)(a)(II)",
   "The account cannot be referred without the required majority vote recorded at the specified meeting.",
   ⟨["An association or its manager proposes to refer a delinquent account to a collection agency or attorney."],
    ["A majority of the executive board voted to refer it in a recorded vote at the required meeting."]⟩⟩,
  ⟨"Interest above 8% per year", "38-33.3-209.5(8)(a)",
   "The association may not charge interest at that annual rate on the specified debt.",
   ⟨["The association charges interest on unpaid assessments, fines or fees.",
     "The interest rate exceeds 8% per year."],[]⟩⟩,
  ⟨"Fee for a total balance statement", "38-33.3-209.5(8)(b)",
   "The association may not assess a fee or other charge to recover the cost of providing that statement.",
   ⟨["A unit owner is given a statement of the total amount owed.",
     "The association charges the owner to recover the cost of providing it."],[]⟩⟩,
  ⟨"Payment priority for assessments", "38-33.3-316.3(1), (4)",
   "The association must credit assessments first. Only the remaining payment goes to fines, fees or other charges.",
   ⟨["The owner occupies the unit and makes a payment directly to the association.",
     "Assessments and at least one fine, fee or other charge are unpaid."],[]⟩⟩,
  ⟨"First payment plan negotiation", "38-33.3-316.3(1)",
   "The association or debt holder must make a good-faith effort to coordinate a qualifying payment plan with this owner.",
   ⟨["The association or its debt holder or assignee is collecting past-due assessments.",
     "The owner occupies the unit."],
    ["This owner previously entered a payment plan under this section."]⟩⟩,
  ⟨"Repayment option shorter than 18 months", "38-33.3-316.3(1)–(2)",
   "The negotiated plan must permit payment in equal installments over at least eighteen months. An owner can elect faster repayment.",
   ⟨["This is a negotiated repayment plan under the cited statute for an owner-occupant.",
     "The plan requires full repayment in less than eighteen months."],[]⟩⟩,
  ⟨"Foreclosure while current on a plan", "38-33.3-316.3(3.5)",
   "The association, holder or assignee cannot foreclose the lien while the owner complies with that plan.",
   ⟨["This is a statutory lien under section 38-33.3-316.",
     "The owner is complying with all terms of a payment plan required by section 38-33.3-316.3."],[]⟩⟩,
  ⟨"Foreclosure for fines alone", "38-33.3-209.5(8)(c)",
   "The association may not foreclose this assessment lien. Recording a lien and foreclosing on it are separate actions.",
   ⟨["The association seeks foreclosure on an assessment lien.",
     "All secured debt consists of fines, costs or attorney fees related only to those fines, or a combination of those amounts."],[]⟩⟩,
  ⟨"Foreclosure below six months of assessments", "38-33.3-316(11)(a)(I)",
   "The balance does not meet the statutory threshold for this foreclosure.",
   ⟨["The property is a unit in a condominium or planned community.",
     "The association or lien holder seeks to foreclose the statutory lien.",
     "The qualifying secured balance is less than six months of common expense assessments under the adopted budget."],[]⟩⟩,
  ⟨"Foreclosure without a unit-specific vote", "38-33.3-316(11)(a)(II)",
   "The board itself must formally authorize the action by a recorded vote for this specific unit.",
   ⟨["The property is a unit in a condominium or planned community.",
     "The association or lien holder seeks to foreclose the statutory lien."],
    ["The executive board authorized legal action against this particular unit by a recorded vote."]⟩⟩,
  ⟨"Judicial foreclosure after missed installments", "38-33.3-209.5(7)(a)(III)(B)",
   "The required three missed installments are absent. The association cannot begin this judicial foreclosure on these facts.",
   ⟨["The association wants to start judicial foreclosure on a delinquency in assessments.",
     "The owner timely accepted the statutory written repayment offer.",
     "Fewer than three monthly installments went unpaid beyond the fifteen-day grace period."],[]⟩⟩,
  ⟨"Early payoff of an accepted plan", "38-33.3-209.5(7)(b)",
   "The unit owner may elect to pay off the remaining balance at any time during the plan.",
   ⟨["The unit owner entered a repayment plan under subsection (7)(a).",
     "The owner wants to pay the remaining balance in full while the plan is in effect."],[]⟩⟩,
  ⟨"Accessory unit at a detached home", "38-33.3-106.5(4) and 29-35-402 to -403",
   "The covered association provision is void to the extent it imposes this prohibited restriction on the creation of an accessory dwelling unit. This covers both earlier and later provisions.",
   ⟨["The site is in a subject jurisdiction under section 29-35-402(21) or a certified ADU supportive jurisdiction.",
     "The proposal is for a qualifying accessory dwelling unit at a single-unit detached dwelling.",
     "The restriction is of a kind prohibited by section 29-35-403, accounting for the parcel and all exceptions."],
    ["This is a reasonable restriction as defined in section 38-33.3-106.5(4)(c)."]⟩⟩,
  ⟨"Housing in a transit or neighborhood center", "38-33.3-106.5(5) and 29-35-103, 29-35-202",
   "A provision restricting housing development more than the applicable local law is void on these facts, whether adopted before or after May 13, 2024.",
   ⟨["The property lies within a statutory transit center or neighborhood center.",
     "A declaration, bylaw or rule restricts housing development more than the applicable local law in that center."],[]⟩⟩,
  ⟨"New restriction on a zoning-allowed ADU", "38-33.3-106.5(6)",
   "The association may not prohibit or restrict construction of this accessory dwelling unit under subsection (6). Other permitting duties still apply.",
   ⟨["The unit will be on the same lot as an existing or proposed primary residence.",
     "Local zoning otherwise allows construction of the accessory dwelling unit.",
     "The declaration was recorded, or the bylaw or rule adopted or amended, on or after July 1, 2024."],
    ["The governing instrument already contained this restriction on May 30, 2024."]⟩⟩,
  ⟨"New restriction on middle housing", "38-33.3-106.5(6)",
   "The association may not prohibit or restrict this construction under subsection (6). This does not dispense with permits.",
   ⟨["The project is a two-to-four-unit residential structure, townhome building or cottage cluster of up to four units.",
     "Local zoning otherwise allows that use on the property.",
     "The declaration was recorded, or the bylaw or rule adopted or amended, on or after July 1, 2024."],
    ["The governing instrument already contained this restriction on May 30, 2024."]⟩⟩,
  ⟨"Producing records without a statement of purpose", "38-33.3-317(2)(a)",
   "The association cannot require a statement of proper purpose as a condition of production. Separate restrictions on use and membership lists still apply.",
   ⟨["An owner or authorized agent seeks an association record available for examination and copying.",
     "The association conditions production on stating a proper purpose."],[]⟩⟩,
  ⟨"Electronic copies of association records", "38-33.3-317(2), (5)",
   "The right to copy these records includes receiving them by electronic transmission when available.",
   ⟨["The unit owner has the right to copy the requested records after any required fees and restrictions.",
     "The owner requests electronic transmission.",
     "Electronic transmission is available."],[]⟩⟩,
  ⟨"Copy charge above the estimate", "38-33.3-317(4), (8)",
   "The charge exceeds the estimated cost allowed by this provision. Confirm whether a later estimate was made and may control.",
   ⟨["An association charges for copies of records.",
     "The charge exceeds the applicable estimated cost including copying, mailing and necessary special processing."],
    ["The association includes time-share units."]⟩⟩,
  ⟨"Delay after a certified records request", "38-33.3-317(4.5), (8)",
   "The penalty provision applies on these facts. Its accrual starts on the eleventh business day after receipt. The 30-calendar-day trigger is separate. Verify damages and the applicable cap.",
   ⟨["A unit owner is entitled to inspection or copying of the requested records.",
     "The association received the written request by certified mail with return receipt requested.",
     "All required fees have been paid or none are due.",
     "The association failed to allow access within 30 calendar days after both receipt and any required payment."],
    ["The association includes time-share units."]⟩⟩,
  ⟨"Member telephone and email privacy", "38-33.3-317(3.5)(b)",
   "The association must withhold these personal details. Consent for publication to other members and residents must be in writing and can be withdrawn.",
   ⟨["An association would disclose a member’s or resident’s personal phone number or email address to other members or residents.",
     "The details are private contact information outside any required public listing."],
    ["There is valid prior written consent for this disclosure that has not been withdrawn."]⟩⟩,
  ⟨"Personal financial data in association records", "38-33.3-317(3.5)(b)",
   "The bank account information must be withheld. An exception for sharing phone numbers and email addresses does not extend to bank details.",
   ⟨["The association maintains records containing personal bank account information of a member or resident.",
     "A request for association records would disclose that information."],[]⟩⟩,
  ⟨"No commercial use of association records", "38-33.3-317(7)",
   "Association records and the information they contain cannot be used for this commercial purpose.",
   ⟨["The material is an association record or information in an association record.",
     "The proposed use is commercial."],[]⟩⟩,
  ⟨"Retaining recent voting records", "38-33.3-317(1)(n)",
   "The association must maintain ballots, proxies and other records of the vote for one year. Inspection and redaction present separate issues.",
   ⟨["The association holds ballots, proxies or other records of a unit owner vote.",
     "Less than one year has passed since that election, action or vote."],[]⟩⟩,
  ⟨"Turnover of property after management ends", "38-33.3-317(9)(a)",
   "The former manager must transfer association property to the association or its new manager within 45 days without charging the association. Proprietary programs may be retained if the association’s data is delivered.",
   ⟨["A covered association terminated or did not renew its agreement with a management company on or after August 12, 2026.",
     "The item is association property, money, records, account information or data in the former manager’s possession."],[]⟩⟩,
  ⟨"Daily amount for a missed management transfer", "38-33.3-317(9)(b)(II)",
   "The former company owes $250 per business day of noncompliance under this provision. Other losses or remedies are separate.",
   ⟨["A former association manager is subject to the statutory 45-day transfer duty effective August 12, 2026.",
     "The deadline has passed and the former company remained in violation for at least one business day."],
    ["The association and former manager agreed otherwise in writing."]⟩⟩,
  ⟨"Owners calling a special meeting", "38-33.3-308(1)",
   "Owners holding this share of votes may call the special meeting. A lower threshold in the bylaws may allow another group to call one as well.",
   ⟨["This is a special meeting of the unit owners in a covered association.",
     "The owners requesting the meeting hold at least twenty percent of the association’s votes."],[]⟩⟩,
  ⟨"Owner meeting notice outside 10 to 50 days", "38-33.3-308(1)",
   "This notice falls outside the statutory window. Check delivery method, agenda, addresses and any later notice separately.",
   ⟨["A covered owner meeting is being convened.",
     "The hand-delivered or mailed notice went out fewer than ten or more than fifty days before the meeting.",
     "There was no other notice complying with the statutory notice window."],[]⟩⟩,
  ⟨"Email notice to requesting owners", "38-33.3-308(2)(b)",
   "When electronic means are available, the association must email the meeting notice to owners who requested it and gave their email address. For a special meeting, send it as soon as possible and at least 24 hours before the meeting.",
   ⟨["Electronic notice is available for this association’s meeting of unit owners.",
     "This owner requested email notices and provided an email address."],
    ["The association includes time-share units."]⟩⟩,
  ⟨"Speaking before the board votes", "38-33.3-308(2.5)",
   "At an appropriate time before voting, the board must permit owners or their designated representatives to speak on the issue, subject to reasonable time limits and rules for opposing views.",
   ⟨["At an open meeting of the association’s board, the board is going to vote on an issue under discussion.",
     "An owner or written representative seeks an opportunity to speak on the issue before the vote."],
    ["The association includes time-share units."]⟩⟩,
  ⟨"Adopting a rule in a closed session", "38-33.3-308(6)",
   "An executive session cannot be used to adopt this rule. A return to regular session permits consideration under the other applicable requirements.",
   ⟨["The association’s board or committee is in executive session.",
     "The board or committee proposes to adopt a rule or regulation during that session."],[]⟩⟩,
  ⟨"Secret ballots in contested board elections", "38-33.3-310(1)(b)",
   "This contested executive board election must use secret ballots. Count and report them under the statutory anonymity and neutrality requirements.",
   ⟨["There is a contested election to an executive board position."],
    ["Governing documents provide for delegates to elect the board on behalf of owners.",
     "The association includes time-share units."]⟩⟩,
  ⟨"Secret ballot requested by 20% at a meeting", "38-33.3-310(1)(b)(I)(B)",
   "The matter must go to a secret ballot. Owners present and those represented by proxy count toward the request threshold.",
   ⟨["The matter affects the common interest community and all owners are entitled to vote on it.",
     "A quorum is present.",
     "At least 20% of owners present or represented by proxy request a secret ballot."],
    ["The association includes time-share units."]⟩⟩,
  ⟨"Proxy with an expired term", "38-33.3-310(2)(b)",
   "The proxy has expired. An earlier date in the proxy may end it sooner. A later date cannot extend it beyond eleven months under this rule.",
   ⟨["The association is considering a proxy in a covered unit-owner vote.",
     "At least eleven months have passed since the dated proxy was given."],[]⟩⟩
]

/-- Enumerate each complete truth assignment so the browser displays a Lean
    result for every selection. Input order is required facts then exclusions. -/
def assignments : List String → List Scenario
  | [] => [⟨[], []⟩]
  | f :: fs =>
    let rest := assignments fs
    rest.map (fun x => ⟨x.present, f :: x.absent⟩) ++ rest.map (fun x => ⟨f :: x.present, x.absent⟩)

theorem assignment_count (questions : List String) :
    (assignments questions).length = 2 ^ questions.length := by
  induction questions with
  | nil => rfl
  | cons f fs ih => simp [assignments, ih, Nat.pow_succ, Nat.mul_two]

def Protection.questions (p : Protection) := p.scope.required ++ p.scope.excluded

def Protection.answers (p : Protection) :=
  (assignments p.questions).map (fun x => p.scope.check x == .applies)

theorem protected_iff (p : Protection) (x : Scenario) :
    (p.scope.check x == .applies) = true ↔
    x.Consistent ∧ (∀ f, f ∈ p.scope.required → f ∈ x.present) ∧
      (∀ f, f ∈ p.scope.excluded → f ∈ x.absent) := by
  rw [beq_iff_eq,Scope.applies_iff]

end ColoradoLaw.HOA
