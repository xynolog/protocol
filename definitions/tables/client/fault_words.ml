open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Client_fault_words

let v =
  Author.table "client" "fault-words" ~stamp
    {
      comment =
        "What every SDK says of a value's first fault \
         (definitions/schemas/client/types/fault.ml), word for word: the words \
         a refusal of a frame, a payload, an answer or a job's params ends \
         with, and what the `refusals` module's `faultSaid` gives \
         (definitions/tables/client/surface.ml). A fault is said by the row of \
         its `reason` that is of a member where its `member` is not empty, and \
         of the value itself where it is. No row says that the value itself is \
         lacking: what is lacking is a member, which the fault names.";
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
