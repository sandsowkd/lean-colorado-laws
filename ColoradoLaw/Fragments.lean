import Std

namespace ColoradoLaw.Fragments

/-- A grammatical reading of a clause, conditional on legal applicability and
    resolution of the actor and action to the same meaning. No applicability
    is inferred from a phrase match. -/
inductive Force where
  | required
  | prohibited
  deriving Repr, BEq, DecidableEq

structure Fragment where
  record : Nat
  force : Force
  actor : String
  action : String
  deriving Repr

def Force.satisfied (f : Force) (performed : Bool) : Prop :=
  match f with
  | .required => performed = true
  | .prohibited => performed = false

def Fragment.holds (f : Fragment) (inScope performed : Bool) : Prop :=
  inScope = true → f.force.satisfied performed

def opposite (a b : Fragment) : Bool :=
  a.actor == b.actor && a.action == b.action && decide (a.force ≠ b.force)

theorem opposite_iff (a b : Fragment) :
    opposite a b = true ↔
    a.actor = b.actor ∧ a.action = b.action ∧
    ¬ ∃ performed, a.holds true performed ∧ b.holds true performed := by
  simp only [opposite, Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq, Fragment.holds, Force.satisfied]
  cases a.force <;> cases b.force <;> simp [and_assoc]

theorem scope_condition (a b : Fragment) (different : opposite a b = true)
    (activeA activeB : Bool) :
    (¬ ∃ p, a.holds activeA p ∧ b.holds activeB p) ↔ activeA = true ∧ activeB = true := by
  have opposed := ((opposite_iff a b).mp different).2.2
  cases activeA <;> cases activeB
  · simp [Fragment.holds]
  · cases h : b.force <;> simp [Fragment.holds, Force.satisfied, h]
  · cases h : a.force <;> simp [Fragment.holds, Force.satisfied, h]
  · simp [opposed]

def decode (line : String) : Option Fragment := do
  let [serial, modal, actor, action] := line.splitOn "\t" | none
  let record ← serial.toNat?
  let force ← match modal with
    | "shall" | "must" => some Force.required
    | "shall not" | "must not" | "may not" | "no" => some Force.prohibited
    | _ => none
  if actor.isEmpty || action.isEmpty then none else some ⟨record,force,actor,action⟩

#guard (decode "10\tshall not\towner\tdisplay a sign").map (·.force) == some .prohibited
#guard decode "10\tmay\towner\tdisplay a sign" |>.isNone
end ColoradoLaw.Fragments
