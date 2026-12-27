open Xynolog_protocol_schema

let v =
  Author.component "JobAttempt"
    (Author.schema
       ~description:
         "One time that somebody took a job, counted from 1 by the dispatcher. \
          It is open from when they took it until they gave the job back or \
          said how it ended. A job that is taken again is in a new attempt, \
          whoever takes it."
       ~type_:[ Integer ] ~minimum:1. ~maximum:9007199254740991. ())

(* The member that names an attempt, wherever it stands: [description] says of
   what. *)
let member description =
  ("attempt", Author.schema ~ref_:(Author.ref v) ~description ())

(* The two members by which a write says which job it is for: [description] says
   what is written. They stand together or not at all. *)
let job description =
  ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ~description ())

let of_that_job =
  "The attempt of that job in which this is written, which its sender holds. \
   With `jobId`, and never without."

let cited description = [ job description; member of_that_job ]

(* The same two as fields of an upload's form, which are text. *)
let cited_in_a_form description =
  [
    job description;
    ( "attempt",
      Author.schema
        ~description:(of_that_job ^ " In decimal digits.")
        ~type_:[ String ] ~pattern:"^[1-9][0-9]{0,15}$" () );
  ]

(* What each way to end an attempt states: which attempt, and how it ended. *)
let settled outcome =
  [
    ( "_userId",
      Author.schema ~ref_:(Author.ref User_id.v)
        ~description:
          "The emitter's verified DID, injected by the gateway. Clients do not \
           set this."
        () );
    Instrument.on_command;
    ("jobId", Author.schema ~ref_:(Author.ref Job_id.v) ());
    member "The sender's attempt, which this ends.";
    ( "outcome",
      Author.schema ~type_:[ String ] ~enum:[ String_literal outcome ] () );
  ]

let required_of_settled = [ "jobId"; "attempt"; "outcome" ]
