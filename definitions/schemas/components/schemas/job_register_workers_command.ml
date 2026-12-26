open Xynolog_protocol_schema

let client =
  Author.schema
    ~description:
      "The client that says it, by an id it makes when it begins. Its numbers \
       count from there."
    ~type_:[ String ] ~pattern:"^[A-Za-z0-9_-]{1,64}$" ()

let number =
  Author.schema
    ~description:
      "Which of its client's registrations this is, counted from 1. One with a \
       lower number than the last of that client changes nothing."
    ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. ()

let v =
  Author.component "JobRegisterWorkersCommand"
    (Author.schema
       ~description:
         "An account says which workers it runs, all of them, in place of what \
          it said last. It is answered with the jobs they hold."
       ~type_:[ Object ]
       ~properties:
         [
           ( "_userId",
             Author.schema ~ref_:(Author.ref User_id.v)
               ~description:
                 "The emitter's verified DID, injected by the gateway. Clients \
                  do not set this."
               () );
           ("client", client);
           ("number", number);
           ( "workers",
             Author.schema
               ~description:
                 "Every worker of the account. None: it runs none any more."
               ~type_:[ Array ]
               ~items:(Author.schema ~ref_:(Author.ref Job_worker.v) ())
               ~max_items:256 () );
         ]
       ~required:[ "client"; "number"; "workers" ]
       ~additional_properties:(Boolean_schema false) ())
