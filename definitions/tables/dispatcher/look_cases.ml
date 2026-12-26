open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Dispatcher_look_cases

let v =
  Author.table "dispatcher" "look-cases" ~stamp
    {
      comment =
        "What the dispatcher does about one resource's text by the rule for \
         texts (definitions/tables/dispatcher/rules.ml), and with a `mark` job \
         on that resource by what the job needs \
         (definitions/tables/jobs/needs.ml), as every dispatcher must answer \
         it (JOBS.md § What the dispatcher asks for itself). A look goes by \
         what is so, and never by what was seen to happen, so a case states \
         three things: what the record holds of the resource, the jobs the \
         queue has, and what the resource's log tells of jobs. A job in both \
         is as the queue has it. The rule is looked at first: `rule` is what \
         it does, and `mark` what then becomes of a pending `mark` job on the \
         resource. The rule goes through its own jobs for these bytes from the \
         first number up: to the first number nothing is known of, which it \
         asks for, or to one that stops it. A dispatcher runs every case \
         through what decides, with neither a record nor a queue behind it, \
         and fails on a difference.";
      now = "2026-06-03T12:00:00.000Z";
      cases =
        [
          {
            why = "a file that is its own text";
            resource =
              Some { text_source = "decode"; archived = false; text = false };
            queue = [];
            log = [];
            rule = Nothing;
            mark = Handed_out;
          };
          {
            why = "a file that has no text: a worker says so of the job";
            resource =
              Some { text_source = "none"; archived = false; text = false };
            queue = [];
            log = [];
            rule = Nothing;
            mark = Handed_out;
          };
          {
            why = "an archived file that is its own text";
            resource =
              Some { text_source = "decode"; archived = true; text = false };
            queue = [];
            log = [];
            rule = Nothing;
            mark = Handed_out;
          };
          {
            why =
              "a resource the record does not have: a worker says so of the job";
            resource = None;
            queue = [];
            log = [];
            rule = Nothing;
            mark = Handed_out;
          };
          {
            why =
              "a PDF whose text is there, or a decline, whoever added it and \
               with whatever it was read";
            resource =
              Some { text_source = "derived"; archived = false; text = true };
            queue = [];
            log = [];
            rule = Nothing;
            mark = Handed_out;
          };
          {
            why = "a PDF whose text is there, and whose job is still open";
            resource =
              Some { text_source = "derived"; archived = false; text = true };
            queue =
              [
                {
                  job = "rule-1";
                  status = Running;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Nothing;
            mark = Handed_out;
          };
          {
            why = "an archived PDF with its text";
            resource =
              Some { text_source = "derived"; archived = true; text = true };
            queue = [];
            log = [];
            rule = Nothing;
            mark = Handed_out;
          };
          {
            why =
              "an archived PDF without one: none is made of it, so a job on it \
               is ended";
            resource =
              Some { text_source = "derived"; archived = true; text = false };
            queue = [];
            log = [];
            rule = Nothing;
            mark = Ended { ended = "text-archived"; by = None };
          };
          {
            why = "an archived PDF without one, which somebody asked for";
            resource =
              Some { text_source = "derived"; archived = true; text = false };
            queue =
              [
                {
                  job = "person";
                  status = Pending;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Nothing;
            mark = Kept;
          };
          {
            why = "a PDF without a text, of which nothing is known";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log = [];
            rule = Asks { asks = "rule-1" };
            mark = Kept;
          };
          {
            why = "a PDF with new bytes, whose earlier ones had their text";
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
            rule = Asks { asks = "rule-1" };
            mark = Kept;
          };
          {
            why = "a PDF with new bytes, whose earlier ones were given up on";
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
            rule = Asks { asks = "rule-1" };
            mark = Kept;
          };
          {
            why = "a job for its text is waiting, which the rule asked for";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Pending;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Waits { waits = "rule-1" };
            mark = Kept;
          };
          {
            why = "a job for its text is running, which the rule asked for";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Running;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Waits { waits = "rule-1" };
            mark = Kept;
          };
          {
            why = "a job for its text is open, which somebody asked for";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "person";
                  status = Pending;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Waits { waits = "person" };
            mark = Kept;
          };
          {
            why =
              "a job for the text of bytes it had before is open, which the \
               rule asked for";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "earlier-rule-1";
                  status = Running;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Asks { asks = "rule-1" };
            mark = Kept;
          };
          {
            why =
              "a job for the text of bytes it had before is open, which \
               somebody asked for";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "earlier-person";
                  status = Pending;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Asks { asks = "rule-1" };
            mark = Kept;
          };
          {
            why =
              "an archived PDF without a text, of whose earlier bytes somebody \
               asked for one";
            resource =
              Some { text_source = "derived"; archived = true; text = false };
            queue =
              [
                {
                  job = "earlier-person";
                  status = Pending;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Nothing;
            mark = Ended { ended = "text-archived"; by = None };
          };
          {
            why = "the job that made it is running: it makes the text too";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "maker";
                  status = Running;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Waits { waits = "maker" };
            mark = Kept;
          };
          {
            why =
              "the job that made it is running, and it has had other bytes \
               since: that job makes a text of the first";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "earlier-maker";
                  status = Running;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Asks { asks = "rule-1" };
            mark = Kept;
          };
          {
            why = "the job that made it has ended, and left it without a text";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "maker";
                  status = Complete;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Asks { asks = "rule-1" };
            mark = Kept;
          };
          {
            why =
              "the job that made it is not in the queue: it was another \
               knowledge base's, or ended long ago";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue = [];
            log = [];
            rule = Asks { asks = "rule-1" };
            mark = Kept;
          };
          {
            why =
              "somebody's own job for its text failed for good, and the rule \
               has not asked yet";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "person";
                  status = Failed;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = Some Deterministic;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Asks { asks = "rule-1" };
            mark = Kept;
          };
          {
            why = "the job was put back after a failure, and the queue has it";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Pending;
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
            rule = Waits { waits = "rule-1" };
            mark = Kept;
          };
          {
            why =
              "the job completed, and there is no text: it is not asked for \
               again";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Complete;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Gives_up { gives_up = "rule-1" };
            mark = Ended { ended = "text-not-left"; by = Some "rule-1" };
          };
          {
            why =
              "the same, by the log alone, once the queue has let go of the job";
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
            rule = Gives_up { gives_up = "rule-1" };
            mark = Ended { ended = "text-not-left"; by = Some "rule-1" };
          };
          {
            why = "the job failed, and would fail again";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Failed;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = Some Deterministic;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Gives_up { gives_up = "rule-1" };
            mark = Ended { ended = "text-failed"; by = Some "rule-1" };
          };
          {
            why = "the same, by the log alone";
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
            rule = Gives_up { gives_up = "rule-1" };
            mark = Ended { ended = "text-failed"; by = Some "rule-1" };
          };
          {
            why =
              "the job failed because the reader's provider withheld its answer";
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
            rule = Gives_up { gives_up = "rule-1" };
            mark = Ended { ended = "text-failed"; by = Some "rule-1" };
          };
          {
            why =
              "the job found that the file held bytes the record does not say \
               it has, and no event has given the display its bytes since the \
               job started, as where somebody changed the file by hand: it is \
               not asked for again";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Complete;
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
                Job_event
                  {
                    job = "rule-1";
                    event = Job_started;
                    at = "2026-06-03T10:58:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
              ];
            rule = Gives_up { gives_up = "rule-1" };
            mark = Ended { ended = "text-not-left"; by = Some "rule-1" };
          };
          {
            why =
              "the same, but the display was given these bytes after the job \
               started, and before it ended: no worker has read them";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Complete;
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
                Job_event
                  {
                    job = "rule-1";
                    event = Job_started;
                    at = "2026-06-03T10:58:00.000Z";
                    failure_class = None;
                    will_retry = None;
                    anchored_text = None;
                  };
                Given { given = "2026-06-03T10:59:00.000Z" };
              ];
            rule = Asks { asks = "rule-2" };
            mark = Kept;
          };
          {
            why =
              "the job found the display to have other bytes, and these came \
               back after it: the text is asked for again, by the log alone";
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
                    event = Job_started;
                    at = "2026-05-25T12:01:00.000Z";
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
            rule = Asks { asks = "rule-2" };
            mark = Kept;
          };
          {
            why =
              "the job was tried twice, and these bytes came back between the \
               two: the second attempt has seen them";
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
                    event = Job_started;
                    at = "2026-05-25T12:01:00.000Z";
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
                    event = Job_started;
                    at = "2026-05-25T12:05:00.000Z";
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
            rule = Gives_up { gives_up = "rule-1" };
            mark = Ended { ended = "text-not-left"; by = Some "rule-1" };
          };
          {
            why =
              "asked for again so, and the second job ended so too, with no \
               such event since";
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
                    event = Job_started;
                    at = "2026-05-25T12:01:00.000Z";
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
                    event = Job_started;
                    at = "2026-05-25T12:05:00.000Z";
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
            rule = Gives_up { gives_up = "rule-2" };
            mark = Ended { ended = "text-not-left"; by = Some "rule-2" };
          };
          {
            why =
              "three jobs ended so, and these bytes came back after each: none \
               is a failure, and none is counted as one";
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
                    event = Job_started;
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
                    event = Job_started;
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
                    event = Job_started;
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
            rule = Asks { asks = "rule-4" };
            mark = Kept;
          };
          {
            why =
              "the job read these bytes and would fail again, and they were \
               given to the display once more: what it found of them holds";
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
                    event = Job_started;
                    at = "2026-05-25T12:01:00.000Z";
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
            rule = Gives_up { gives_up = "rule-1" };
            mark = Ended { ended = "text-failed"; by = Some "rule-1" };
          };
          {
            why =
              "the rule has given up, and somebody has asked for the text since";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Failed;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = Some Deterministic;
                  anchored_text = None;
                };
                {
                  job = "person";
                  status = Pending;
                  completed_at = None;
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Waits { waits = "person" };
            mark = Kept;
          };
          {
            why = "somebody cancelled the job";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Cancelled;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = None;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Gives_up { gives_up = "rule-1" };
            mark = Ended { ended = "text-cancelled"; by = Some "rule-1" };
          };
          {
            why =
              "somebody cancelled the job before a worker had it, by the log \
               alone";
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
            rule = Gives_up { gives_up = "rule-1" };
            mark = Ended { ended = "text-cancelled"; by = Some "rule-1" };
          };
          {
            why = "the job failed for a passing reason, an hour ago";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-1";
                  status = Failed;
                  completed_at = Some "2026-06-03T11:00:00.000Z";
                  failure_class = Some Transient;
                  anchored_text = None;
                };
              ];
            log = [];
            rule = Later { later = "rule-1" };
            mark = Ended { ended = "text-failed"; by = Some "rule-1" };
          };
          {
            why = "the same, a day ago but for a millisecond, by the log";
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
            rule = Later { later = "rule-1" };
            mark = Ended { ended = "text-failed"; by = Some "rule-1" };
          };
          {
            why = "a whole day after it";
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
            rule = Asks { asks = "rule-2" };
            mark = Kept;
          };
          {
            why = "a failure with no class is a passing one";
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
            rule = Asks { asks = "rule-2" };
            mark = Kept;
          };
          {
            why = "the second job is open";
            resource =
              Some { text_source = "derived"; archived = false; text = false };
            queue =
              [
                {
                  job = "rule-2";
                  status = Running;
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
            rule = Waits { waits = "rule-2" };
            mark = Kept;
          };
          {
            why = "two failed for a passing reason";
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
            rule = Asks { asks = "rule-3" };
            mark = Kept;
          };
          {
            why = "three did: it is not asked for again";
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
            rule = Gives_up { gives_up = "rule-3" };
            mark = Ended { ended = "text-failed"; by = Some "rule-3" };
          };
          {
            why =
              "the queue was cleared while a worker had the job: the record \
               holds that worker to its id, so another is asked for, at once";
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
            rule = Asks { asks = "rule-2" };
            mark = Kept;
          };
          {
            why =
              "the queue was cleared while the job waited to be tried again: a \
               worker had had it";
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
            rule = Asks { asks = "rule-2" };
            mark = Kept;
          };
          {
            why =
              "jobs that were lost so are no failures, and do not count to \
               three";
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
            rule = Asks { asks = "rule-4" };
            mark = Kept;
          };
        ];
    }
