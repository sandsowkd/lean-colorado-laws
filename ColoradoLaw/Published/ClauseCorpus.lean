import ColoradoLaw.Fragments

namespace ColoradoLaw.Published.ClauseCorpus

open ColoradoLaw.Fragments

/-- Parse one tab-separated occurrence per line. Record identifiers refer to
    sources/records.tsv in the full archive. -/
def fragments (raw : String) : Except String (Array Fragment) := do
  let mut result := #[]
  for line in raw.splitOn "\n" do
    if line.isEmpty then continue
    let some value := decode line | throw s!"Invalid fragment at row {result.size + 1}"
    result := result.push value
  if result.isEmpty then throw "Empty clause table"
  return result

end ColoradoLaw.Published.ClauseCorpus
