import Std

namespace ColoradoLaw.Catalog

/-- Position in the source index is the identifier used by fragments and
    references. Multiple documents may have the same citation. -/
structure Entry where
  authority : String
  citation : String
  url : String
  deriving Repr

def parse (lines : Array String) : Except String (Array Entry) := do
  let mut result := #[]
  for line in lines do
    let [id, authority, cite, url] := line.splitOn "\t"
      | throw s!"Malformed record {result.size}"
    if id.toNat? != some result.size then throw s!"Expected record {result.size}, got {id}"
    result := result.push ⟨authority, cite, url⟩
  if result.isEmpty then throw "Empty source index"
  return result

def load (path : System.FilePath := "sources/records.tsv") : IO (Array Entry) := do
  IO.ofExcept (parse (← IO.FS.lines path))

#guard (parse #["1\tState\t§ 1\tURL"]).toOption.isNone
#guard (parse #["0\tState\t§ 1\tURL", "1\tState\t§ 1\tURL"]).toOption.map Array.size == some 2

end ColoradoLaw.Catalog
