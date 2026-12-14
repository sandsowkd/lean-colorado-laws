import Lean
import ColoradoLaw.HOA
open Lean ColoradoLaw.HOA

def main : IO Unit := do
  let mut rows : Array Json := #[]
  for p in protections do
    let results := p.answers
    if results.count true != 1 then throw (IO.userError s!"Check scope for {p.title}")
    rows := rows.push <| Json.mkObj [
      ("title",toJson p.title),("citation",toJson p.citation),
      ("consequence",toJson p.consequence),("questions",toJson p.questions),
      ("answers",toJson results)]
  IO.println (Json.arr rows).compress
