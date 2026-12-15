import Std

/-- Count physical lines, including blank lines and comments. Restrict the
    walk to the project's source roots so Lake artifacts are never counted. -/
def main : IO Unit := do
  let mut total := 0
  let mut count := 0
  let mut generated := 0
  let mut modules := 0
  for dir in #[".", "ColoradoLaw", "formal", "ColoradoLaw/Published"] do
    for item in ← (System.FilePath.mk dir).readDir do
      if item.path.extension != some "lean" then continue
      let file := ← IO.FS.Handle.mk item.path .read
      let mut lines := 0
      repeat
        let line ← file.getLine
        if line.isEmpty then break
        lines := lines + 1
      total := total + lines
      count := count + 1
      if dir == "ColoradoLaw/Published" && item.fileName != "ClauseCorpus.lean" then
        generated := generated + lines
        modules := modules + 1
  IO.println s!"Models, proofs and tools: {total-generated} lines in {count-modules} files"
  IO.println s!"Generated publications and metadata: {generated} lines in {modules} files"
  IO.println s!"Total: {total} lines in {count} Lean files"
