(* Lean writes this (lean/WriteRules.lean), and nobody else does. *)

open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Steward_rules

let v =
  Author.table "steward" "rules" ~stamp
    {
      comment =
        "The rules by which the Steward asks for jobs (STEWARD.md § The \
         rules). A rule is an implication and what makes its conclusion so: \
         wherever `where` is so, `holds` must be, and where it is not, `make` \
         is asked for. Each is whole, and knows of no other. Its words are the \
         facts of definitions/tables/steward/words.ml, and those that are \
         defined here, by the ways for each to be so. STEWARD.md shows each \
         rule and each definition as it is printed from here, and the compiler \
         refuses a page that shows it otherwise. The Steward carries out what \
         is here, and knows no rule and no word that is defined by its name.";
      definitions =
        [
          {
            word = "textual";
            of_ = [ "c" ];
            ways =
              [
                {
                  name = "own";
                  where = [ { not = None; word = "decoded"; of_ = [ "c" ] } ];
                };
                {
                  name = "read";
                  where = [ { not = None; word = "derived"; of_ = [ "c" ] } ];
                };
              ];
          };
          {
            word = "text";
            of_ = [ "r"; "c" ];
            ways =
              [
                {
                  name = "own";
                  where =
                    [
                      { not = None; word = "content"; of_ = [ "r"; "c" ] };
                      { not = None; word = "decoded"; of_ = [ "c" ] };
                    ];
                };
                {
                  name = "read";
                  where =
                    [
                      { not = None; word = "derived"; of_ = [ "c" ] };
                      { not = None; word = "anchored"; of_ = [ "r"; "c" ] };
                    ];
                };
              ];
          };
        ];
      rules =
        [
          {
            name = "resource-text";
            where =
              [
                { not = None; word = "resource"; of_ = [ "r" ] };
                { not = Some (); word = "archived"; of_ = [ "r" ] };
                { not = None; word = "content"; of_ = [ "r"; "c" ] };
                { not = None; word = "textual"; of_ = [ "c" ] };
              ];
            holds = { word = "text"; of_ = [ "r"; "c" ] };
            make =
              {
                job_type = Yield;
                yields = Some Anchored_text;
                of_ = [ "r"; "c" ];
              };
            for_ = { of_ = [ "r" ] };
            retry = { count = 3; every_ms = 86400000 };
          };
        ];
      pause_after_count = 3;
    }
