open Xynolog_protocol_schema

let from_sequence : Xynolog_protocol_schema.Openapi.(parameter or_ref) =
  Inline
    {
      name = "fromSequence";
      in_ = Query;
      required = true;
      description = Some "The first sequence number wanted, inclusive.";
      schema =
        Author.schema ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
          ();
    }

(* The read of one kind of stream by position, at `/events/` and the name of
   one: [of_] is what the stream is of, and [id], where the record has more
   than one of the kind, the path parameter that says which: its name, what it
   is, and its kind of id. *)
let reading ~name ~operation_id ~of_ ?id () =
  Author.path_item Archivist name
    {
      get =
        Some
          {
            operation_id;
            summary =
              "The events of " ^ of_
              ^ " from one sequence number, a page at a time";
            description =
              "The events of the stream of " ^ of_
              ^ " whose sequence number is at least `fromSequence`, in log \
                 order: at most `x-xynolog-limits.maxEvents` of them, with the \
                 sequence number of the stream's last event. A reader that \
                 wants every event from there asks again from the sequence \
                 after the last one it was given, until it has the last. A \
                 stream of any kind is read so, at `/events/` and its name. \
                 These are the reads of the event log by position this surface \
                 serves: the gateway reads a resource's to replay a scope a \
                 subscriber resumes, and to say where the scope begins for one \
                 with no position in it, and a service that follows the record \
                 reads a stream to take what was not delivered to it.";
            tags = None;
            security = [ [ ("serviceAccount", []) ] ];
            parameters =
              Some
                (match id with
                | None -> [ from_sequence ]
                | Some (name, description, kind) ->
                    [
                      Inline
                        {
                          name;
                          in_ = Path;
                          required = true;
                          description = Some description;
                          schema = Author.schema ~ref_:(Author.ref kind) ();
                        };
                      from_sequence;
                    ]);
            request_body = None;
            responses =
              [
                ( "200",
                  Inline
                    {
                      description =
                        "The events, possibly none, and the stream's last \
                         sequence number.";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas
                                         .Archivist_events_response
                                         .v)
                                    ();
                              } );
                          ];
                    } );
                ( "400",
                  Inline
                    {
                      description =
                        (match id with
                        | Some (name, _, _) ->
                            "`" ^ name
                            ^ "` is not one, or `fromSequence` is not an \
                               integer of at least 1."
                        | None ->
                            "`fromSequence` is not an integer of at least 1.");
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas.Error_response.v)
                                    ();
                              } );
                          ];
                    } );
                ("401", Ref (Author.file_ref Archivist_unauthorized.v));
                ( "500",
                  Inline
                    {
                      description = "The stream could not be read.";
                      headers = None;
                      content =
                        Some
                          [
                            ( "application/json",
                              {
                                schema =
                                  Author.schema
                                    ~ref_:
                                      (Author.ref
                                         Definitions_schemas.Error_response.v)
                                    ();
                              } );
                          ];
                    } );
              ];
            limits = Some [ ("maxEvents", Count 1000) ];
          };
      put = None;
      post = None;
    }

let v =
  reading ~name:"get-resource-events" ~operation_id:"getResourceEvents"
    ~of_:"a resource"
    ~id:
      ( "resourceId",
        "The resource whose stream is read; percent-encoded.",
        Definitions_schemas.Resource_id.v )
    ()
