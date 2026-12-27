open Xynolog_protocol_schema

let v =
  Author.schema_file "conformance" "ConformanceStep"
    (Author.schema
       ~description:
         "One step of a case of the conformance corpus \
          (definitions/schemas/conformance/conformance_case.ml): each is told \
          apart by the member only it requires. conformance/sdk/README.md, \"A \
          case\", says what each does."
       ~one_of:
         [
           Author.schema ~title:"Let"
             ~description:"Name values for later steps." ~type_:[ Object ]
             ~properties:
               [
                 ( "let",
                   Author.schema
                     ~description:"Each name, and the value it takes."
                     ~type_:[ Object ]
                     ~additional_properties:
                       (Author.schema
                          ~comment:
                            "An argument's value, or a pattern that resolves \
                             to one (conformance/sdk/README.md, \"Values\"): \
                             JSON by nature."
                          ())
                     ~min_properties:1 () );
               ]
             ~required:[ "let" ] ~additional_properties:(Boolean_schema false)
             ();
           Author.schema ~title:"Driver"
             ~description:
               "Ask the driver for an operation. It must succeed, with \
                `returns` when given, or fail with `fails`. With `as`, the \
                step does not wait: a later `settles` step does."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "driver",
                   Author.schema
                     ~description:
                       "The operation (conformance/sdk/README.md, \
                        \"Operations\")."
                     ~type_:[ String ] ~min_length:1 () );
                 ( "with",
                   Author.schema ~description:"The operation's arguments."
                     ~type_:[ Object ]
                     ~additional_properties:
                       (Author.schema
                          ~comment:
                            "An argument's value, or a pattern that resolves \
                             to one (conformance/sdk/README.md, \"Values\"): \
                             JSON by nature."
                          ())
                     () );
                 ( "returns",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
                 ( "fails",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
                 ( "as",
                   Author.schema
                     ~description:
                       "The operation's name, for the `settles` or `abandon` \
                        step that ends it."
                     ~type_:[ String ] ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
               ]
             ~required:[ "driver" ]
             ~additional_properties:(Boolean_schema false)
             ~not_:(Author.schema ~required:[ "returns"; "fails" ] ())
             ();
           Author.schema ~title:"Abandon"
             ~description:
               "Abandon an operation started with `as`, as its caller would."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "abandon",
                   Author.schema ~description:"The operation." ~type_:[ String ]
                     ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
               ]
             ~required:[ "abandon" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Settles"
             ~description:
               "An operation started with `as` settles: it succeeded, with \
                `returns` when given; or failed with `fails`; or, `abandoned`, \
                it ended because the case abandoned it and reported nothing."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "settles",
                   Author.schema ~description:"The operation." ~type_:[ String ]
                     ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
                 ( "returns",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
                 ( "fails",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
                 ( "abandoned",
                   Author.schema
                     ~description:"It ended because the case abandoned it."
                     ~type_:[ Boolean ] ~const:(Bool_literal true) () );
               ]
             ~required:[ "settles" ]
             ~additional_properties:(Boolean_schema false)
             ~not_:
               (Author.schema
                  ~any_of:
                    [
                      Author.schema ~required:[ "returns"; "fails" ] ();
                      Author.schema ~required:[ "returns"; "abandoned" ] ();
                      Author.schema ~required:[ "fails"; "abandoned" ] ();
                    ]
                  ())
             ();
           Author.schema ~title:"Wire"
             ~description:
               "The next request the client put on the wire is this operation, \
                with each field given."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "wire",
                   Author.schema
                     ~description:
                       "The operation of the gateway's API, by its method and \
                        path."
                     ~type_:[ String ] ~pattern:"^(GET|POST|PUT|DELETE|PATCH) /"
                     () );
                 ( "at",
                   Author.schema
                     ~description:
                       "When it is read: on arrival, once answered (the \
                        default), or once its stream has caught up."
                     ~type_:[ String ]
                     ~enum:
                       [
                         String_literal "arrival";
                         String_literal "answer";
                         String_literal "live";
                       ]
                     () );
                 ( "status",
                   Author.schema ~ref_:(Author.ref Http_status.v)
                     ~description:"The status it was answered with." () );
                 ( "params",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature. The values its path and its query carried."
                     () );
                 ( "body",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature. Its body."
                     () );
                 ( "token",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature. The bearer token it carried."
                     () );
                 ( "headers",
                   Author.schema
                     ~description:
                       "The request's headers named here, each as a pattern; \
                        headers not named are not compared."
                     ~type_:[ Object ]
                     ~additional_properties:
                       (Author.schema
                          ~comment:
                            "A value the case expects, as a pattern \
                             (conformance/sdk/README.md, \"Values\"): JSON by \
                             nature."
                          ())
                     () );
                 ( "answer",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature. The body it was answered with."
                     () );
                 ( "as",
                   Author.schema
                     ~description:"The request's name, for a later step."
                     ~type_:[ String ] ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
                 ( "follows",
                   Author.schema
                     ~description:
                       "A request named earlier, which was answered before \
                        this one arrived."
                     ~type_:[ String ] ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
                 ( "waited",
                   Author.schema
                     ~description:
                       "A request named earlier, answered with a Retry-After, \
                        which this one waited out."
                     ~type_:[ String ] ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
               ]
             ~required:[ "wire" ] ~additional_properties:(Boolean_schema false)
             ();
           Author.schema ~title:"Carried"
             ~description:
               "The stream a wire step named has carried this frame to the \
                client."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "carried",
                   Author.schema ~description:"The stream." ~type_:[ String ]
                     ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
                 ( "is",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
               ]
             ~required:[ "carried"; "is" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Closed"
             ~description:
               "The request a `wire` step named has ended with no answer \
                reaching the client: the client closed it, or the proxy kept \
                the gateway's answer from it (`answer-lost`)."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "closed",
                   Author.schema ~description:"The request." ~type_:[ String ]
                     ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
               ]
             ~required:[ "closed" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Progress"
             ~description:
               "An upload started with `as`, and not yet settled, has reported \
                all of it sent: every report states the same total, none \
                states less than the one before, and the last states the \
                total."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "progress",
                   Author.schema ~description:"The upload." ~type_:[ String ]
                     ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
               ]
             ~required:[ "progress" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"State"
             ~description:"The transport comes to report this state."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "state",
                   Author.schema
                     ~ref_:(Author.ref Connection_state.v)
                     ~description:"The state." () );
               ]
             ~required:[ "state" ] ~additional_properties:(Boolean_schema false)
             ();
           Author.schema ~title:"Stays"
             ~description:
               "The transport is in this state and has reported no other since \
                the case last read its state."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "stays",
                   Author.schema
                     ~ref_:(Author.ref Connection_state.v)
                     ~description:"The state." () );
               ]
             ~required:[ "stays" ] ~additional_properties:(Boolean_schema false)
             ();
           Author.schema ~title:"Frame"
             ~description:
               "The next frame the client delivers on this channel is this one."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "frame",
                   Author.schema ~description:"The channel." ~type_:[ String ]
                     ~min_length:1 () );
                 ( "is",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
               ]
             ~required:[ "frame"; "is" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Frames"
             ~description:
               "The client delivers this many more frames on this channel. \
                What they are is held, as every frame is, to what the gateway \
                sent."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "frames",
                   Author.schema ~description:"The channel." ~type_:[ String ]
                     ~min_length:1 () );
                 ( "count",
                   Author.schema ~description:"How many more."
                     ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                     () );
               ]
             ~required:[ "frames"; "count" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Error"
             ~description:
               "The next failure on the client's error stream is this one."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "error",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
               ]
             ~required:[ "error" ] ~additional_properties:(Boolean_schema false)
             ();
           Author.schema ~title:"Backend"
             ~description:
               "The backend does something (conformance/sdk/README.md, \
                \"Backend directives\")."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "backend",
                   Author.schema ~description:"The directive." ~type_:[ String ]
                     ~enum:
                       [
                         String_literal "listen";
                         String_literal "emit";
                         String_literal "record";
                         String_literal "content";
                         String_literal "description";
                         String_literal "annotations";
                         String_literal "representation";
                         String_literal "conversation";
                         String_literal "conversation-run";
                         String_literal "uploaded";
                         String_literal "added";
                         String_literal "address-opened";
                         String_literal "refuse";
                         String_literal "unanswered";
                         String_literal "answer-lost";
                         String_literal "hold";
                         String_literal "release";
                         String_literal "rechunk";
                         String_literal "carry";
                         String_literal "cut";
                         String_literal "down";
                         String_literal "up";
                         String_literal "archivist";
                       ]
                     () );
                 ( "with",
                   Author.schema ~description:"The directive's arguments."
                     ~type_:[ Object ]
                     ~additional_properties:
                       (Author.schema
                          ~comment:
                            "An argument's value, or a pattern that resolves \
                             to one (conformance/sdk/README.md, \"Values\"): \
                             JSON by nature."
                          ())
                     () );
                 ( "turnedAway",
                   Author.schema
                     ~description:
                       "On an `emit` alone: its payload is one a client turns \
                        away, and how (conformance/sdk/README.md, \"Backend \
                        directives\"). Every corpus walk reads it, and reads \
                        every other payload whole."
                     ~one_of:
                       [
                         Author.schema
                           ~description:
                             "A client refuses the payload: it reads none of \
                              it."
                           ~type_:[ String ] ~const:(String_literal "refused")
                           ();
                         Author.schema ~type_:[ Object ]
                           ~properties:
                             [
                               ( "readWithout",
                                 Author.schema
                                   ~description:
                                     "The members a client reads the payload \
                                      without, each named by the names of the \
                                      members it is within and its own joined \
                                      by dots: what it holds there is no value \
                                      it recognizes, which a reader leaves \
                                      out."
                                   ~type_:[ Array ]
                                   ~items:
                                     (Author.schema ~type_:[ String ]
                                        ~pattern:
                                          "^[A-Za-z_][A-Za-z0-9_]*(\\.[A-Za-z_][A-Za-z0-9_]*)*$"
                                        ())
                                   ~min_items:1 ~unique_items:true () );
                             ]
                           ~required:[ "readWithout" ]
                           ~additional_properties:(Boolean_schema false) ();
                       ]
                     () );
               ]
             ~required:[ "backend" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Quiet"
             ~description:
               "The client puts nothing more on the wire for this many \
                milliseconds."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "quiet",
                   Author.schema ~description:"How long, in milliseconds."
                     ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991.
                     () );
               ]
             ~required:[ "quiet" ] ~additional_properties:(Boolean_schema false)
             ();
           Author.schema ~title:"Observe"
             ~description:
               "Live: an observer, named by `as`, begins observing a live \
                query."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "observe",
                   Author.schema ~description:"The live query."
                     ~type_:[ Object ]
                     ~properties:
                       [
                         ( "query",
                           Author.schema
                             ~description:
                               "The live query, by its name in \
                                definitions/tables/client/refresh.ml."
                             ~type_:[ String ] ~min_length:1 () );
                         ( "resource",
                           Author.schema
                             ~comment:
                               "An argument's value, or a pattern that \
                                resolves to one (conformance/sdk/README.md, \
                                \"Values\"): JSON by nature. The resource a \
                                query kept per resource or per annotation is \
                                of."
                             () );
                         ( "annotation",
                           Author.schema
                             ~comment:
                               "An argument's value, or a pattern that \
                                resolves to one (conformance/sdk/README.md, \
                                \"Values\"): JSON by nature. The annotation a \
                                query kept per annotation is of."
                             () );
                         ( "conversation",
                           Author.schema
                             ~comment:
                               "An argument's value, or a pattern that \
                                resolves to one (conformance/sdk/README.md, \
                                \"Values\"): JSON by nature. The conversation \
                                a query kept per conversation or per run is \
                                of."
                             () );
                         ( "run",
                           Author.schema
                             ~comment:
                               "An argument's value, or a pattern that \
                                resolves to one (conformance/sdk/README.md, \
                                \"Values\"): JSON by nature. The run a query \
                                kept per run is of."
                             () );
                         ( "search",
                           Author.schema
                             ~comment:
                               "An argument's value, or a pattern that \
                                resolves to one (conformance/sdk/README.md, \
                                \"Values\"): JSON by nature. What \
                                `matchedResources` searches for."
                             () );
                         ( "filters",
                           Author.schema
                             ~comment:
                               "An argument's value, or a pattern that \
                                resolves to one (conformance/sdk/README.md, \
                                \"Values\"): JSON by nature. The filters of a \
                                query kept per set of filters, or per resource \
                                and set of filters."
                             () );
                       ]
                     ~required:[ "query" ]
                     ~additional_properties:(Boolean_schema false) () );
                 ( "as",
                   Author.schema ~description:"The observer." ~type_:[ String ]
                     ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
               ]
             ~required:[ "observe"; "as" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Leave"
             ~description:"Live: the observer stops observing."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "leave",
                   Author.schema ~description:"The observer." ~type_:[ String ]
                     ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
               ]
             ~required:[ "leave" ] ~additional_properties:(Boolean_schema false)
             ();
           Author.schema ~title:"Reaches"
             ~description:"Live: the observer comes to hold this state."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "reaches",
                   Author.schema ~description:"The observer." ~type_:[ String ]
                     ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
                 ( "state",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
               ]
             ~required:[ "reaches"; "state" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Holds"
             ~description:"Live: the state the observer holds now is this one."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "holds",
                   Author.schema ~description:"The observer." ~type_:[ String ]
                     ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
                 ( "state",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
               ]
             ~required:[ "holds"; "state" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Completes"
             ~description:"Live: the observer's live query completes."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "completes",
                   Author.schema ~description:"The observer." ~type_:[ String ]
                     ~pattern:"^[A-Za-z][A-Za-z0-9]*$" () );
               ]
             ~required:[ "completes" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema
             ~ref_:(Author.ref Conformance_bus_fetch.v)
             ~description:
               "Live: the next request the client makes of a service is this \
                request on the bus."
             ();
           Author.schema
             ~ref_:(Author.ref Conformance_http_fetch.v)
             ~description:
               "Live: the next request the client makes of a service is this \
                read over HTTP."
             ();
           Author.schema ~title:"Fetches"
             ~description:
               "Live: the next requests the client makes of a service are \
                these, in whatever order it makes them."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "fetches",
                   Author.schema ~description:"The requests." ~type_:[ Array ]
                     ~items:
                       (Author.schema
                          ~one_of:
                            [
                              Author.schema
                                ~ref_:(Author.ref Conformance_bus_fetch.v)
                                ();
                              Author.schema
                                ~ref_:(Author.ref Conformance_http_fetch.v)
                                ();
                            ]
                          ())
                     ~min_items:2 () );
               ]
             ~required:[ "fetches" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Scopes"
             ~description:
               "Live: the client's stream comes to name exactly these scopes."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "scopes",
                   Author.schema ~description:"The scopes." ~type_:[ Array ]
                     ~items:
                       (Author.schema
                          ~comment:
                            "An argument's value, or a pattern that resolves \
                             to one (conformance/sdk/README.md, \"Values\"): \
                             JSON by nature."
                          ())
                     () );
               ]
             ~required:[ "scopes" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Claimed"
             ~description:
               "A worker case: the next job the worker reports as claimed, as \
                it read the record."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "claimed",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
               ]
             ~required:[ "claimed" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Refused"
             ~description:
               "A worker case: the next refusal of a claim the worker reports."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "refused",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
               ]
             ~required:[ "refused" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Signalled"
             ~description:
               "A worker case: the next held job whose cancellation the worker \
                says was signalled."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "signalled",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
               ]
             ~required:[ "signalled" ]
             ~additional_properties:(Boolean_schema false) ();
           Author.schema ~title:"Stalled"
             ~description:
               "A worker case: the next held job the worker says has stalled."
             ~type_:[ Object ]
             ~properties:
               [
                 ( "stalled",
                   Author.schema
                     ~comment:
                       "A value the case expects, as a pattern \
                        (conformance/sdk/README.md, \"Values\"): JSON by \
                        nature."
                     () );
               ]
             ~required:[ "stalled" ]
             ~additional_properties:(Boolean_schema false) ();
         ]
       ())
