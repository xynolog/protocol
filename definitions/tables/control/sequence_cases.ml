open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Control_sequence_cases

(* What the client sends. *)

let line message =
  Line
    {
      line =
        Yojson.Safe.to_string (`Assoc (("jsonrpc", `String "2.0") :: message));
    }

let version = ("apiVersion", `String "control.xynolog.org/v1alpha1")

let asked id method_ params =
  line [ ("id", id); ("method", `String method_); ("params", `Assoc params) ]

let ask id method_ = asked id method_ [ version ]

let signal id =
  asked id "service.signal"
    [
      version;
      ("target", `Assoc [ ("kind", `String "local"); ("root", `String "/kb") ]);
      ("instance", `String "dispatcher-2");
      ("signal", `String "term");
    ]

let cancel id =
  line
    [
      ("method", `String "notifications/cancelled");
      ("params", `Assoc [ ("requestId", id) ]);
    ]

(* What an operation does. *)

let tell operation = Tell { operation }
let give_up_turn operation = Give_up_turn { operation }
let finish operation = Finish { operation }

(* What comes of it. *)

let begins operation = Begins { operation }
let told id = Told { id }
let result id = Result { answer = { id } }

let cancelled ~may_still_run id =
  Error
    {
      answer =
        {
          id = Some id;
          error =
            {
              code = -32000;
              data =
                Some
                  {
                    code = "control.cancelled";
                    retryable = false;
                    fields = None;
                    supported = None;
                    may_still_run = Some may_still_run;
                  };
            };
        };
    }

let refused =
  Error { answer = { id = None; error = { code = -32600; data = None } } }

let v =
  Author.table "control" "sequence-cases" ~stamp
    {
      comment =
        "What the launcher's control server does with several requests \
         (contract/LAUNCHER-CONTROL.md): each case is a control server from \
         its start, a step at a time. `does` is what happens, and `seen` is \
         everything that comes of it, in no order. An operation is what a \
         request runs, and `operation` says which: that of the request the \
         launcher took at that place, counted from 0. What an operation does \
         is said here, so whoever holds a launcher to these gives it \
         operations that do no more than they are told. Lean holds its steps \
         to them (lean/). definitions/tables/control/lean_sequence_cases.ml \
         has more, which Lean writes.";
      cases =
        [
          {
            why =
              "Turns are given in the order the requests came, one at a time.";
            steps =
              [
                { does = ask (`Int 1) "workers.list"; seen = [ begins 0 ] };
                { does = ask (`Int 2) "roots.list"; seen = [] };
                { does = ask (`Int 3) "workers.list"; seen = [] };
                { does = finish 0; seen = [ result (`Int 1); begins 1 ] };
                { does = finish 1; seen = [ result (`Int 2); begins 2 ] };
                { does = finish 2; seen = [ result (`Int 3) ] };
              ];
          };
          {
            why =
              "A request that isn't exclusive begins at once, beside the \
               operation that holds the turn.";
            steps =
              [
                { does = ask (`Int 1) "stack.start"; seen = [ begins 0 ] };
                { does = signal (`Int 2); seen = [ begins 1 ] };
                { does = tell 1; seen = [ told (`Int 2) ] };
                { does = tell 0; seen = [ told (`Int 1) ] };
                { does = finish 1; seen = [ result (`Int 2) ] };
              ];
          };
          {
            why =
              "A start that is cancelled goes on, and holds its turn to its \
               end. Nothing more is said of it.";
            steps =
              [
                { does = ask (`Int 1) "stack.start"; seen = [ begins 0 ] };
                { does = ask (`Int 2) "workers.list"; seen = [] };
                {
                  does = cancel (`Int 1);
                  seen = [ cancelled ~may_still_run:true (`Int 1) ];
                };
                { does = tell 0; seen = [] };
                { does = finish 0; seen = [ begins 1 ] };
                { does = finish 1; seen = [ result (`Int 2) ] };
              ];
          };
          {
            why =
              "A start that is cancelled as it waits never runs, and the turn \
               goes to the next.";
            steps =
              [
                { does = ask (`Int 1) "workers.list"; seen = [ begins 0 ] };
                { does = ask (`Int 2) "stack.start"; seen = [] };
                { does = ask (`Int 3) "roots.list"; seen = [] };
                {
                  does = cancel (`Int 2);
                  seen = [ cancelled ~may_still_run:false (`Int 2) ];
                };
                { does = finish 0; seen = [ result (`Int 1); begins 2 ] };
                { does = finish 2; seen = [ result (`Int 3) ] };
              ];
          };
          {
            why = "An operation that gives up its turn goes on beside the next.";
            steps =
              [
                { does = ask (`Int 1) "logs.follow"; seen = [ begins 0 ] };
                { does = ask (`Int 2) "workers.list"; seen = [] };
                { does = give_up_turn 0; seen = [ begins 1 ] };
                { does = tell 0; seen = [ told (`Int 1) ] };
                { does = finish 1; seen = [ result (`Int 2) ] };
                {
                  does = cancel (`Int 1);
                  seen = [ cancelled ~may_still_run:true (`Int 1) ];
                };
                { does = finish 0; seen = [] };
              ];
          };
          {
            why =
              "A request whose id is in flight is refused, under no id. That \
               is looked at before its method and its params are.";
            steps =
              [
                { does = ask (`Int 1) "workers.list"; seen = [ begins 0 ] };
                { does = ask (`Int 1) "launcher.about"; seen = [ refused ] };
                { does = ask (`Int 1) "stack.restart"; seen = [ refused ] };
                {
                  does = asked (`Int 1) "launcher.about" [];
                  seen = [ refused ];
                };
                { does = finish 0; seen = [ result (`Int 1) ] };
              ];
          };
          {
            why =
              "An id can be used again once its request is answered, though \
               the operation goes on. What is said under it is of the last \
               request that was asked under it.";
            steps =
              [
                { does = ask (`Int 1) "stack.start"; seen = [ begins 0 ] };
                {
                  does = cancel (`Int 1);
                  seen = [ cancelled ~may_still_run:true (`Int 1) ];
                };
                { does = signal (`Int 1); seen = [ begins 1 ] };
                { does = tell 0; seen = [] };
                { does = tell 1; seen = [ told (`Int 1) ] };
                {
                  does = cancel (`Int 1);
                  seen = [ cancelled ~may_still_run:true (`Int 1) ];
                };
              ];
          };
          {
            why = "The integer 1 and the string 1 are two ids.";
            steps =
              [
                { does = ask (`Int 1) "workers.list"; seen = [ begins 0 ] };
                {
                  does = ask (`String "1") "launcher.about";
                  seen = [ begins 1 ];
                };
                {
                  does = cancel (`String "1");
                  seen = [ cancelled ~may_still_run:true (`String "1") ];
                };
                { does = finish 0; seen = [ result (`Int 1) ] };
              ];
          };
          {
            why =
              "Once its stdin closes, the launcher cancels each request in \
               flight, and exits when the last operation has ended.";
            steps =
              [
                { does = ask (`Int 1) "workers.list"; seen = [ begins 0 ] };
                { does = ask (`Int 2) "roots.list"; seen = [] };
                { does = ask (`Int 3) "launcher.about"; seen = [ begins 2 ] };
                {
                  does = Close;
                  seen =
                    [
                      cancelled ~may_still_run:true (`Int 1);
                      cancelled ~may_still_run:false (`Int 2);
                      cancelled ~may_still_run:true (`Int 3);
                    ];
                };
                { does = finish 2; seen = [] };
                { does = finish 0; seen = [ Exits ] };
              ];
          };
        ];
    }
