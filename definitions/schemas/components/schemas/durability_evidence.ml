open Xynolog_protocol_schema

let v =
  Author.component "DurabilityEvidence"
    (Author.schema
       ~description:
         "How a job's annotations were established as durable — the \
          OBSERVATION, never a conclusion drawn from it. 'acknowledged': the \
          event log confirmed the batch (mark:commit-ok). 'probe-confirmed': \
          the acknowledgement was lost and a later read found the batch's last \
          annotation present — true, but a weaker claim than an ack, since it \
          rests on the log appending a batch in order and stopping at the \
          first failure. 'probe-refused': the acknowledgement was lost, and \
          the service that answers the read refused it, under any code or \
          none. This does NOT assert the annotations are absent, since a read \
          that failed for its own reasons is refused too. 'probe-unreachable': \
          the acknowledgement was lost, and that service did not answer the \
          read, so nothing was established either way: no reply came, or the \
          reply was `peer-unavailable`, the gateway's word that no service is \
          connected to answer. Every other code is the service's own answer, \
          one added later included. ABSENT means the question never arose: a \
          job that committed no annotations. Never defaulted: a manufactured \
          value here is a claim nobody made, in a log nobody can rewrite."
       ~type_:[ String ]
       ~enum:
         [
           String_literal "acknowledged";
           String_literal "probe-confirmed";
           String_literal "probe-refused";
           String_literal "probe-unreachable";
         ]
       ())
