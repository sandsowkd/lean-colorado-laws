import ColoradoLaw.Fragments

namespace ColoradoLaw.JointDuties
open ColoradoLaw.Fragments

/- Each Boolean variable is a single actor acting on one normalized phrase
   on one occasion. The caller must first choose a common scope, resolve
   exceptions and precedence, and identify actions that actually coincide.
   Without these steps the procedure only tests a grammatical abstraction. -/

abbrev Key := String × String
def key (f : Fragment) : Key := (f.actor, f.action)

/-- One decision per actor and action, shared by *all* active occurrences.
    The index may distinguish two occurrences even in the same paragraph. -/
def Satisfies {ι : Type} (items : ι → Fragment) (active : ι → Bool) (plan : Key → Bool) :=
  ∀ i, (items i).holds (active i) (plan (key (items i)))

def Obstruction {ι : Type} (items : ι → Fragment) (active : ι → Bool) :=
  ∃ i j, active i = true ∧ active j = true ∧ opposite (items i) (items j) = true

theorem key_force (a b : Fragment) :
    opposite a b = true ↔ key a = key b ∧ a.force ≠ b.force := by
  simp [opposite,key]

theorem excludes_plan {ι : Type} {items : ι → Fragment} {active : ι → Bool}
    (clash : Obstruction items active) (plan : Key → Bool) : ¬ Satisfies items active plan := by
  obtain ⟨i,j,hi,hj,h⟩ := clash
  intro feasible
  have left := feasible i
  have right := feasible j
  rw [hi,(key_force _ _).mp h |>.1] at left
  rw [hj] at right
  exact ((opposite_iff _ _).mp h).2.2 ⟨_,left,right⟩

/-- An explicit construction for a finite family. Do exactly the things
    demanded by at least one active requirement. -/
def leastPlan {ι : Type} (indices : List ι) (items : ι → Fragment) (active : ι → Bool)
    (k : Key) : Bool :=
  indices.any fun i => active i && decide ((items i).force = .required) && decide (key (items i) = k)

theorem leastPlan_true {ι : Type} (indices : List ι) (items : ι → Fragment) (active : ι → Bool)
    (k : Key) :
    leastPlan indices items active k = true ↔
      ∃ i ∈ indices, active i = true ∧ (items i).force = .required ∧ key (items i) = k := by
  simp [leastPlan,and_assoc]

theorem construct_plan {ι : Type} (indices : List ι) (all : ∀ i, i ∈ indices)
    (items : ι → Fragment) (active : ι → Bool) (clean : ¬ Obstruction items active) :
    Satisfies items active (leastPlan indices items active) := by
  intro i hi
  unfold Force.satisfied
  cases fi : (items i).force with
  | required =>
    exact (leastPlan_true _ _ _ _).mpr ⟨i,all i,hi,fi,rfl⟩
  | prohibited =>
    apply Bool.eq_false_iff.mpr
    intro present
    obtain ⟨j,_,hj,fj,eq⟩ := (leastPlan_true _ _ _ _).mp present
    exact clean ⟨j,i,hj,hi,(key_force _ _).mpr ⟨eq,by simp [fi,fj]⟩⟩

theorem minimum {ι : Type} (indices : List ι) (items : ι → Fragment) (active : ι → Bool)
    (plan : Key → Bool) (ok : Satisfies items active plan) (k : Key)
    (used : leastPlan indices items active k = true) : plan k = true := by
  obtain ⟨i,_,a,r,e⟩ := (leastPlan_true _ _ _ _).mp used
  have h := ok i a
  simpa [Force.satisfied,r,e] using h

/-- In this language every infeasible family has a two-occurrence witness.
    No bound on the number of clauses per publication is assumed. -/
theorem joint_iff {n : Nat} (items : Fin n → Fragment) (active : Fin n → Bool) :
    (∃ plan, Satisfies items active plan) ↔ ¬ Obstruction items active := by
  constructor
  · rintro ⟨plan,ok⟩ clash
    exact excludes_plan clash plan ok
  · intro h
    exact ⟨_,construct_plan (List.finRange n) (by intro i; exact List.mem_iff_getElem.mpr ⟨i.val, by simp, by simp⟩) items active h⟩

theorem minimal_witness {ι : Type} {items : ι → Fragment} {active : ι → Bool}
    (clash : Obstruction items active) :
    ∃ i j, i ≠ j ∧ active i = true ∧ active j = true ∧
      (¬ ∃ p, (items i).holds true p ∧ (items j).holds true p) ∧
      (∃ p, (items i).holds true p ∧ (items j).holds false p) ∧
      (∃ p, (items i).holds false p ∧ (items j).holds true p) := by
  obtain ⟨i,j,hi,hj,h⟩ := clash
  refine ⟨i,j,?_,hi,hj,((opposite_iff _ _).mp h).2.2,?_,?_⟩
  · intro eq
    exact ((key_force _ _).mp h).2 (by rw [eq])
  · cases f : (items i).force <;> simp [Fragment.holds,Force.satisfied,f]
  · cases f : (items j).force <;> simp [Fragment.holds,Force.satisfied,f]

end ColoradoLaw.JointDuties
