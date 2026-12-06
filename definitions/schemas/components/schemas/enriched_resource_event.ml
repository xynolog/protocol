open Xynolog_protocol_schema

let v =
  Author.component "EnrichedResourceEvent"
    (Author.schema
       ~description:
         "Wire format for persisted events delivered over the bus SSE stream \
          (GET /bus/subscribe). Extends StoredEventResponse with optional \
          enrichment fields the EventStore populates from the materialized \
          view at publish time (persistence → view → enrich → notification). \
          Subscribers read the enrichment fields directly to update local \
          caches without an additional fetch."
       ~type_:[ Object ]
       ~all_of:
         [
           Author.schema ~ref_:(Author.ref Stored_event_response.v) ();
           Author.schema ~type_:[ Object ]
             ~properties:
               [
                 ( "annotation",
                   Author.schema ~ref_:(Author.ref Annotation.v)
                     ~description:
                       "Populated for events that mutate an annotation \
                        (mark:added, mark:body-updated, mark:removed). Carries \
                        the post-materialization annotation as it exists in \
                        the view, so subscribers can update local caches \
                        in-place without refetching. Absent for events that \
                        don't touch annotations."
                     () );
               ]
             ();
         ]
       ())
