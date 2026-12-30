/-! What a transport brings to whoever answers, whichever transport it is. -/

namespace Xynolog

/-- What somebody asks. `sender` is who, as the transport verified it, and never as the sender wrote
it. -/
structure Asked (Ask : Type) where
  sender : String
  ask : Ask

end Xynolog
