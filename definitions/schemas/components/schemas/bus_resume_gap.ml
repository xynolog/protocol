open Xynolog_protocol_schema

let no_watermark = "no-last-event-id"

let watermark_failed =
  [ "unparseable-last-event-id"; "scope-mismatch"; "retention-exceeded" ]

let unread = "query-error"
let strings = List.map (fun reason -> Schema.String_literal reason)

(* What ties the members to the reason: a gap that stands at a place in the
   record says where, and one about a watermark says which. *)
let of_reasons reasons ?required ~without () =
  Author.schema
    ~properties:[ ("reason", Author.schema ~enum:(strings reasons) ()) ]
    ?required
    ~not_:(Author.schema ~required:[ without ] ())
    ()

let v =
  Author.component "BusResumeGap"
    (Author.schema
       ~description:
         "The payload of `bus:resume-gap`: the client cannot trust that it has \
          every persisted event of a scope and must refetch what it caches for \
          it. Either the scope's `lastEventId` could not be honoured, or its \
          entry carried none, and events may have been recorded after the \
          client last asked and before the stream carried the scope. Written \
          by the gateway, never by a participant."
       ~type_:[ Object ]
       ~properties:
         [
           ( "scope",
             Author.schema ~ref_:(Author.ref Resource_id.v)
               ~description:"The scope of the subscription entry it is about."
               () );
           ( "lastSeenId",
             Author.schema
               ~description:
                 "The watermark the entry carried. Absent when it carried none."
               ~type_:[ String ] () );
           ( "metadata",
             Author.schema
               ~description:
                 "Where the gap stands in the resource's record. Stated with \
                  `no-last-event-id`, and with no other reason."
               ~type_:[ Object ]
               ~properties:
                 [
                   ( "sequenceNumber",
                     Author.schema
                       ~description:
                         "The gap stands for every event up to this one, and \
                          those after it follow on the stream. The message's \
                          id carries it (PersistedEventId), so it is sent back \
                          as the scope's `lastEventId`. 0 when the gap stands \
                          before the first event."
                       ~type_:[ Integer ] ~minimum:0. ~maximum:9007199254740991.
                       () );
                 ]
               ~required:[ "sequenceNumber" ]
               ~additional_properties:(Boolean_schema false) () );
           ( "reason",
             Author.schema
               ~description:
                 "`no-last-event-id`: the entry carried no watermark. \
                  `unparseable-last-event-id`: the watermark is not a \
                  PersistedEventId. `scope-mismatch`: it names another scope. \
                  `retention-exceeded`: the record no longer holds the events \
                  after it (what it still holds is replayed first). \
                  `query-error`: the record could not be read, for an entry \
                  with a watermark or with none."
               ~type_:[ String ]
               ~enum:(strings ((no_watermark :: watermark_failed) @ [ unread ]))
               () );
         ]
       ~required:[ "scope"; "reason" ]
       ~one_of:
         [
           of_reasons [ no_watermark ] ~required:[ "metadata" ]
             ~without:"lastSeenId" ();
           of_reasons watermark_failed ~required:[ "lastSeenId" ]
             ~without:"metadata" ();
           of_reasons [ unread ] ~without:"metadata" ();
         ]
       ~additional_properties:(Boolean_schema false) ())
