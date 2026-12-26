open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Steward_look_cases

let v =
  Author.table "steward" "look-cases" ~stamp
    {
      comment =
        "What the Steward does about one resource's text, by one rule, as \
         every Steward must answer it (STEWARD.md § What it does about what is \
         lacking). The rule is `resource-text` \
         (definitions/tables/steward/rules.ml), or the one that is nobody's \
         (definitions/tables/steward/rule_cases.ml), which is about other \
         resources and has other numbers. A look goes by what is so, and never \
         by what was seen to happen, so a case states three things: what the \
         record holds of the resource, the jobs the queue has, and what the \
         resource's log tells of jobs. A job in both is as the queue has it. \
         The rule goes through its own jobs for these bytes from the first \
         number up: to the first number nothing is known of, which it asks \
         for, or to one that stops it. No case is of a rule that pauses. A \
         Steward runs every case through what decides, with neither a record \
         nor a queue behind it, and fails on a difference.";
      now = "2026-06-03T12:00:00.000Z";
      cases =
        [
          {
            why = "a file that is its own text";
            rule = "resource-text";
            resource =
              Some { text_source = "decode"; archived = false; text = false };
            queue = [];
            log = [];
            does = Nothing;
          };
          {
            why = "a file that has no text";
            rule = "resource-text";
            resource =
              Some { text_source = "none"; archived = false; text = false };
            queue = [];
            log = [];
            does = Nothing;
          };
          {
            why = "a resource the record does not have";
            rule = "resource-text";
            resource = None;
            queue = [];
            log = [];
            does = Nothing;
          };
          {
            why =
              "a PDF whose text is there, or a decline, whoever added it and \
               with whatever it was read";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = true };
            queue = [];
            log = [];
            does = Nothing;
          };
          {
            why = "a PDF whose text is there, and whose job is still open";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = true };
            queue =
              [
                {
                  job = "rule-1";
                  status = Running;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Nothing;
          };
          {
            why = "an archived PDF with no text";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = true; text = false };
            queue = [];
            log = [];
            does = Nothing;
          };
          {
            why = "a PDF without a text, of which nothing is known";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why = "a PDF with new bytes, whose earlier ones had their text";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "earlier-rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "earlier-rule-1";
                    event = Job_completed;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = Some Added;
                  };
              ];
            does = Asks { asks = "rule-1" };
          };
          {
            why = "a PDF with new bytes, whose earlier ones were given up on";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "earlier-rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "earlier-rule-1";
                    event = Job_failed;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = Some Deterministic;
                    will_retry = Some false;
                    anchored_text = None;
                  };
              ];
            does = Asks { asks = "rule-1" };
          };
          {
            why = "a job for its text is waiting, which the rule asked for";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Pending;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Waits { waits = "rule-1" };
          };
          {
            why = "a job for its text is running, which the rule asked for";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Running;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Waits { waits = "rule-1" };
          };
          {
            why = "a job for its text is open, which somebody asked for";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "person";
                  status = Pending;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Waits { waits = "person" };
          };
          {
            why =
              "a job for the text of bytes it had before is open, which the \
               rule asked for";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "earlier-rule-1";
                  status = Running;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why =
              "a job for the text of bytes it had before is open, which \
               somebody asked for";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "earlier-person";
                  status = Pending;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why = "the job that made it is running: it makes the text too";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "maker";
                  status = Running;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Waits { waits = "maker" };
          };
          {
            why =
              "the job that made it is running, and it has had other bytes \
               since: that job makes a text of the first";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "earlier-maker";
                  status = Running;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why = "the job that made it has ended, and left it without a text";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "maker";
                  status = Complete;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why =
              "the job that made it is not in the queue: it was another \
               knowledge base's, or ended long ago";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why =
              "somebody's own job for its text failed for good, and the rule \
               has not asked yet";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "person";
                  status = Failed;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = Some Deterministic;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why =
              "the job is to be tried again after a failure, and the queue has \
               it";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Pending;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-06-03T11:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_failed;
                    at = "2026-06-03T11:00:00.000Z";
                    failure_class = Some Transient;
                    will_retry = Some true;
                    anchored_text = None;
                  };
              ];
            does = Waits { waits = "rule-1" };
          };
          {
            why =
              "the job completed, and there is no text: it is not asked for \
               again";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Complete;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why =
              "the same, by the log alone, once the queue has let go of the job";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_completed;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
              ];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why = "the job failed, and would fail again";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Failed;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = Some Deterministic;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why = "the same, by the log alone";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_failed;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = Some Deterministic;
                    will_retry = Some false;
                    anchored_text = None;
                  };
              ];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why =
              "the job failed because the reader's provider withheld its answer";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_failed;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = Some Withheld;
                    will_retry = Some false;
                    anchored_text = None;
                  };
              ];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why =
              "the job found that the file held bytes the record does not say \
               it has, and no event has given the display its bytes since a \
               worker took it, as where somebody changed the file by hand: it \
               is not asked for again";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Complete;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = None;
                  anchored_text = Some Content_unrecorded;
                };
              ];
            log =
              [
                Given { given = "2026-06-03T10:00:00.000Z" };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-06-03T10:57:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
              ];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why =
              "the same, but the display was given these bytes after a worker \
               took the job, and before it ended: no worker has read them";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Complete;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = None;
                  anchored_text = Some Content_unrecorded;
                };
              ];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-06-03T10:57:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Given { given = "2026-06-03T10:59:00.000Z" };
              ];
            does = Asks { asks = "rule-2" };
          };
          {
            why =
              "the job found the display to have other bytes, and these came \
               back after it: the text is asked for again, by the log alone";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_completed;
                    at = "2026-05-25T12:02:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = Some Other_content;
                  };
                Given { given = "2026-05-25T12:03:00.000Z" };
              ];
            does = Asks { asks = "rule-2" };
          };
          {
            why =
              "the job was tried twice, and these bytes came back between the \
               two: the second attempt has seen them";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_failed;
                    at = "2026-05-25T12:02:00.000Z";
                    failure_class = None;
                    will_retry = Some true;
                    anchored_text = None;
                  };
                Given { given = "2026-05-25T12:03:00.000Z" };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:04:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_completed;
                    at = "2026-05-25T12:06:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = Some Content_unrecorded;
                  };
              ];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why =
              "asked for again so, and the second job ended so too, with no \
               such event since";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_completed;
                    at = "2026-05-25T12:02:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = Some Other_content;
                  };
                Given { given = "2026-05-25T12:03:00.000Z" };
                Job_event
                  {
                    job = "rule-2";
                    event = Job_assigned;
                    at = "2026-05-25T12:04:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-2";
                    event = Job_completed;
                    at = "2026-05-25T12:06:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = Some Content_unrecorded;
                  };
              ];
            does = Gives_up { gives_up = "rule-2" };
          };
          {
            why =
              "three jobs ended so, and these bytes came back after each: none \
               is a failure, and none is counted as one";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_completed;
                    at = "2026-05-25T12:01:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = Some Other_content;
                  };
                Given { given = "2026-05-25T12:02:00.000Z" };
                Job_event
                  {
                    job = "rule-2";
                    event = Job_assigned;
                    at = "2026-05-25T12:03:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-2";
                    event = Job_completed;
                    at = "2026-05-25T12:04:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = Some Other_content;
                  };
                Given { given = "2026-05-25T12:05:00.000Z" };
                Job_event
                  {
                    job = "rule-3";
                    event = Job_assigned;
                    at = "2026-05-25T12:06:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-3";
                    event = Job_completed;
                    at = "2026-05-25T12:07:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = Some Other_content;
                  };
                Given { given = "2026-05-25T12:08:00.000Z" };
              ];
            does = Asks { asks = "rule-4" };
          };
          {
            why =
              "the job read these bytes and would fail again, and they were \
               given to the display once more: what it found of them holds";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_failed;
                    at = "2026-05-25T12:02:00.000Z";
                    failure_class = Some Deterministic;
                    will_retry = Some false;
                    anchored_text = None;
                  };
                Given { given = "2026-05-25T12:03:00.000Z" };
              ];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why =
              "the rule has given up, and somebody has asked for the text since";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Failed;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = Some Deterministic;
                  anchored_text = None;
                };
                {
                  job = "person";
                  status = Pending;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Waits { waits = "person" };
          };
          {
            why = "somebody cancelled the job";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Cancelled;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why =
              "somebody cancelled the job before a worker had it, by the log \
               alone";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_cancelled;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
              ];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why = "the job failed for a passing reason, an hour ago";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Failed;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = Some Transient;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Later { later = "rule-1" };
          };
          {
            why = "the same, a day ago but for a millisecond, by the log";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-06-01T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_failed;
                    at = "2026-06-02T12:00:00.001Z";
                    failure_class = Some Transient;
                    will_retry = Some false;
                    anchored_text = None;
                  };
              ];
            does = Later { later = "rule-1" };
          };
          {
            why = "a whole day after it";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-06-01T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_failed;
                    at = "2026-06-02T12:00:00.000Z";
                    failure_class = Some Transient;
                    will_retry = Some false;
                    anchored_text = None;
                  };
              ];
            does = Asks { asks = "rule-2" };
          };
          {
            why = "a failure with no class is a passing one";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-06-01T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_failed;
                    at = "2026-06-01T12:00:00.000Z";
                    failure_class = None;
                    will_retry = Some false;
                    anchored_text = None;
                  };
              ];
            does = Asks { asks = "rule-2" };
          };
          {
            why = "the second job is open";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-2";
                  status = Running;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-06-01T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_failed;
                    at = "2026-06-01T12:00:00.000Z";
                    failure_class = Some Transient;
                    will_retry = Some false;
                    anchored_text = None;
                  };
              ];
            does = Waits { waits = "rule-2" };
          };
          {
            why = "two failed for a passing reason";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-31T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_failed;
                    at = "2026-05-31T12:00:00.000Z";
                    failure_class = Some Transient;
                    will_retry = Some false;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-2";
                    event = Job_assigned;
                    at = "2026-06-01T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-2";
                    event = Job_failed;
                    at = "2026-06-01T12:00:00.000Z";
                    failure_class = Some Transient;
                    will_retry = Some false;
                    anchored_text = None;
                  };
              ];
            does = Asks { asks = "rule-3" };
          };
          {
            why = "three did: it is not asked for again";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_failed;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = Some Transient;
                    will_retry = Some false;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-2";
                    event = Job_assigned;
                    at = "2026-05-31T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-2";
                    event = Job_failed;
                    at = "2026-05-31T12:00:00.000Z";
                    failure_class = Some Transient;
                    will_retry = Some false;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-3";
                    event = Job_assigned;
                    at = "2026-06-02T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-3";
                    event = Job_failed;
                    at = "2026-06-02T12:00:00.000Z";
                    failure_class = Some Transient;
                    will_retry = Some false;
                    anchored_text = None;
                  };
              ];
            does = Gives_up { gives_up = "rule-3" };
          };
          {
            why =
              "the queue was cleared while a worker had the job: the record \
               holds that worker to its id, so another is asked for, at once";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-06-03T11:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
              ];
            does = Asks { asks = "rule-2" };
          };
          {
            why = "the queue was cleared after whoever had the job gave it back";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-06-03T11:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_released;
                    at = "2026-06-03T11:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
              ];
            does = Asks { asks = "rule-2" };
          };
          {
            why =
              "the queue was cleared while the job waited to be tried again: a \
               worker had had it";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-06-03T11:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_failed;
                    at = "2026-06-03T11:00:00.000Z";
                    failure_class = Some Transient;
                    will_retry = Some true;
                    anchored_text = None;
                  };
              ];
            does = Asks { asks = "rule-2" };
          };
          {
            why =
              "jobs that were lost so are no failures, and do not count to \
               three";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-06-02T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-2";
                    event = Job_assigned;
                    at = "2026-06-02T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-3";
                    event = Job_assigned;
                    at = "2026-06-02T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
              ];
            does = Asks { asks = "rule-4" };
          };
          {
            why =
              "a job for its text is open, which was asked of somebody by \
               name: nothing waits for a person";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "person";
                  status = Pending;
                  by_name = Some ();
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why =
              "a job for its text is running, which a person took by its id: \
               nor for this one";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "person";
                  status = Running;
                  by_name = None;
                  by_hand = Some ();
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why =
              "a person is making the resource: whoever makes one by hand \
               makes no text of it";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "maker";
                  status = Running;
                  by_name = None;
                  by_hand = Some ();
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why =
              "a job the rule asked for is running, and a person took it by \
               its id: the text has been asked for";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Running;
                  by_name = None;
                  by_hand = Some ();
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Waits { waits = "rule-1" };
          };
          {
            why =
              "a job for its text is open, which somebody asked for, and its \
               worker was asked to stop: nothing waits for that one";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "person";
                  status = Running;
                  by_name = None;
                  by_hand = None;
                  stop_asked = Some ();
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why =
              "the job that made it is running, and its worker was asked to \
               stop";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "maker";
                  status = Running;
                  by_name = None;
                  by_hand = None;
                  stop_asked = Some ();
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why =
              "a job the rule asked for is running, and its worker was asked \
               to stop: that is as good as cancelled";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Running;
                  by_name = None;
                  by_hand = None;
                  stop_asked = Some ();
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why =
              "a PDF that was archived while the job for its text was open: it \
               lacks nothing, and nothing is waited for";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = true; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Running;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Nothing;
          };
          {
            why =
              "the job added a text, which is gone, and these bytes were given \
               to the display once more: a worker has read them";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_completed;
                    at = "2026-05-25T12:02:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = Some Added;
                  };
                Given { given = "2026-05-25T12:03:00.000Z" };
              ];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why = "the same of a job that said nothing of the text";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-25T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-1";
                    event = Job_completed;
                    at = "2026-05-25T12:02:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Given { given = "2026-05-25T12:03:00.000Z" };
              ];
            does = Gives_up { gives_up = "rule-1" };
          };
          {
            why =
              "two jobs were lost with the queue, and the third failed for a \
               passing reason two days ago: that is the first failure";
            rule = "resource-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log =
              [
                Job_event
                  {
                    job = "rule-1";
                    event = Job_assigned;
                    at = "2026-05-30T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-2";
                    event = Job_assigned;
                    at = "2026-05-31T12:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-3";
                    event = Job_assigned;
                    at = "2026-06-01T11:00:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Job_event
                  {
                    job = "rule-3";
                    event = Job_failed;
                    at = "2026-06-01T12:00:00.000Z";
                    failure_class = Some Transient;
                    will_retry = Some false;
                    anchored_text = None;
                  };
              ];
            does = Asks { asks = "rule-4" };
          };
          {
            why = "by a rule about archived files: a PDF that is not archived";
            rule = "archived-text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log = [];
            does = Nothing;
          };
          {
            why = "by that rule: an archived PDF with no text";
            rule = "archived-text";
            resource =
              Some { text_source = "derived"; archived = true; text = false };
            queue = [];
            log = [];
            does = Asks { asks = "rule-1" };
          };
          {
            why =
              "by that rule, which asks again after an hour: its job failed \
               for a passing reason, an hour ago but for a millisecond";
            rule = "archived-text";
            resource =
              Some { text_source = "derived"; archived = true; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Failed;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T11:00:00.001Z";
                  failure_class = Some Transient;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Later { later = "rule-1" };
          };
          {
            why = "by that rule: a whole hour after it";
            rule = "archived-text";
            resource =
              Some { text_source = "derived"; archived = true; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Failed;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = Some Transient;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Asks { asks = "rule-2" };
          };
          {
            why =
              "by that rule, which gives up after two: two failed for a \
               passing reason";
            rule = "archived-text";
            resource =
              Some { text_source = "derived"; archived = true; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Failed;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T09:00:00.000Z";
                  failure_class = Some Transient;
                  anchored_text = None;
                };
                {
                  job = "rule-2";
                  status = Failed;
                  by_name = None;
                  by_hand = None;
                  stop_asked = None;
                  completed_at = Some "2026-06-03T10:30:00.000Z";
                  failure_class = Some Transient;
                  anchored_text = None;
                };
              ];
            log = [];
            does = Gives_up { gives_up = "rule-2" };
          };
        ];
    }
