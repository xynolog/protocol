open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Client_fault_words

let v =
  Author.table "client" "fault-words" ~stamp
    {
      comment =
        "What every SDK says of a value's first fault \
         (definitions/schemas/client/types/fault.ml), word for word: the words \
         a refusal of a frame, a payload, an answer, a job's params or a \
         service's configuration document ends with, and what the `refusals` \
         module's `faultSaid` gives (definitions/tables/client/surface.ml). A \
         fault's `reason` picks its row, and `ofMember` picks between two rows \
         of one reason: `true` is a fault whose `member` is not empty, `false` \
         one of the value itself, whose `member` is empty. `lacks` has one \
         row, since what a value lacks is always a member of it, which the \
         fault names.";
      faults =
        [
          {
            reason = Lacks;
            of_member = true;
            situation =
              "A member the value lacks: `{member}` is the fault's `member`, \
               the way to it.";
            said = "it has no `{member}`";
          };
          {
            reason = Malformed;
            of_member = true;
            situation =
              "A member of the value that is not what its schema allows: \
               `{member}` is the fault's `member`, the way to it.";
            said = "its `{member}` is malformed";
          };
          {
            reason = Malformed;
            of_member = false;
            situation =
              "The value itself is not what its schema allows, or is no JSON.";
            said = "it is malformed";
          };
        ];
    }
