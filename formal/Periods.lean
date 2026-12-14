import ColoradoLaw.Periods
open ColoradoLaw.Periods

/-- Each row is a conditional reading of this time phrase, before checking
    specific definitions, operative dates or whether the triggering event occurred. -/
def main (args : List String) : IO Unit := do
  let [file] := args | throw (IO.userError "Specify the TSV of statutory periods")
  let rows ← IO.FS.lines file
  for i in [:rows.size] do
    let some row := decode rows[i]! | throw (IO.userError s!"Bad row {i}")
    let mut result := #[]
    for w in [:7] do
      let some days := offset w row.days | throw (IO.userError "No weekend result")
      result := result.push (toString days)
    IO.println s!"{i}\t{row.citation}\t{String.intercalate "," result.toList}"
