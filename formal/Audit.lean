import ColoradoLaw
import Lean.Util.CollectAxioms

open Lean Elab Command

/- Traverse kernel dependencies of theorem constants and safe axioms in the proof library,
    including private and generated theorem declarations. The separate text
    modules are checked by the corpus verifier. -/
run_cmd do
  let env ← getEnv
  let mut names : Array Name := #[]
  let mut proofs := 0
  for (name, info) in env.constants do
    let some mod := env.getModuleIdxFor? name | continue
    let m := env.header.moduleNames[mod.toNat]!
    unless (`ColoradoLaw).isPrefixOf m do continue
    if info.isTheorem then proofs := proofs + 1
    if info.isTheorem || (info.isAxiom && !info.isUnsafe) then names := names.push name
  if names.isEmpty || proofs == 0 then throwError "No declarations to check"
  let walk : CollectAxioms.M Unit := names.forM CollectAxioms.collect
  let (_, st) := (walk.run env).run {}
  let accepted := #[`propext,`Classical.choice,`Quot.sound]
  for a in st.axioms do
    unless accepted.contains a do throwError "Unapproved proof dependency {a}"
  logInfo m!"Audited {names.size} declarations including {proofs} theorem constants. Kernel dependencies: {st.axioms}"
