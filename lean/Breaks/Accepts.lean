import Breaks.Places
import Xynolog.Cases
import Xynolog.Transport
import Printed.Commands

/-! What the Archivist accepts, with a switch at each place, and the cases as that reads them. The
event rules are as they are. -/

variable [Xynolog.Broken]

copied "Xynolog/Accepts/Conversation.lean" then "Xynolog/Accepts/Cases.lean" as Xynolog.Accepts.ways
