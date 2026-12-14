namespace ColoradoLaw

/-- A record transcribed from a published legal text, with its original citation.
    A source record alone does not assert a legal rule. -/
structure SourceRecord where
  citation : String
  heading : String
  text : String

end ColoradoLaw
