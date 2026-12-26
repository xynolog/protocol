open Xynolog_protocol_schema

let v =
  Author.component "JobAppendOkResponse"
    (Author.schema
       ~description:
         "How a job stands by the log of its resource, with the command's \
          event appended if it was. Whoever asked works out from this whether \
          it was, and what they did not know."
       ~type_:[ Object ]
       ~properties:
         [
           ( "count",
             Author.schema
               ~description:
                 "How many of the job's events the log has now, the making of \
                  the job's resource counted as one."
               ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991. () );
           ( "events",
             Author.schema
               ~description:
                 "The events of the job's last attempt, in the order of the \
                  log: its `job:assigned`, and what came after it. Of a job \
                  that nobody has taken, the one that says it was cancelled, \
                  if it was."
               ~type_:[ Array ]
               ~items:
                 (Author.schema ~ref_:(Author.ref Stored_event_response.v) ())
               ~max_items:3 () );
           ( "made",
             Author.schema ~ref_:(Author.ref Job_made.v)
               ~description:
                 "What was made for the job so far. Absent when nothing was \
                  made of a job that makes a resource or a text."
               () );
         ]
       ~required:[ "count"; "events" ] ())
