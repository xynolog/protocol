(* Lean writes this (lean/WriteSequenceCases.lean), and nobody else does. *)

open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Control_lean_sequence_cases

let v =
  Author.table "control" "lean-sequence-cases" ~stamp
    {
      comment =
        "More of what control/sequence-cases.json has, which Lean writes of \
         the steps of a control server (LAUNCHER-CONTROL.md § Requests and \
         turns). Each case is here for a way to be wrong that no case by hand \
         notices, and `why` says which. `axioms` names what of Lean's would be \
         wrong.";
      cases =
        [
          {
            why =
              "something else comes of Control.Server.step, at `.ask id \
               exclusive`, with another `holdsTurn` than `false`, or of \
               Control.Server.step, at `.ask id exclusive`, with `true` for \
               `false`";
            axioms = [ "Xynolog.Control.Server.step" ];
            steps =
              [
                {
                  does =
                    Line
                      {
                        line =
                          "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"launcher.about\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}";
                      };
                  seen = [ Begins { operation = 0 } ];
                };
                {
                  does =
                    Line
                      {
                        line =
                          "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"roots.list\",\"params\":{\"apiVersion\":\"control.xynolog.org/v1alpha1\"}}";
                      };
                  seen = [ Begins { operation = 1 } ];
                };
              ];
          };
        ];
    }
