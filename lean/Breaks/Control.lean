import Breaks.Places
import Printed.Control

/-! What becomes of a request to the control API, with a switch at each place, and the sequences as that
reads them. -/

variable [Xynolog.Broken]

copied "Xynolog/Control/Calls.lean" "Xynolog/Control/Turns.lean" then "Xynolog/Control/Cases.lean"
  as Xynolog.Control.ways
