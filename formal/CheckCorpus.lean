import Lean

/-- Type-check every published module using the environment inherited from
    lake. No library artifacts need to be retained for these large texts. -/
def main : IO Unit := do
  let dir : System.FilePath := "ColoradoLaw/Published"
  let files := ((← dir.readDir).map (·.path)).filter (·.extension == some "lean")
  unless files.any (fun f => f.fileName != some "ClauseCorpus.lean" &&
      f.fileName != some "PriorSessions.lean") do
    throw (IO.userError "No publication texts. Use the main branch or the full archive.")
  for file in files.qsort (fun a b => a.toString < b.toString) do
    let result ← IO.Process.output { cmd := "lean", args := #[file.toString] }
    unless result.exitCode == 0 do
      throw (IO.userError s!"{file}\n{result.stdout}{result.stderr}")
    IO.println s!"Checked {file}"
  IO.println s!"Lean checked all {files.size} modules in {dir}."
